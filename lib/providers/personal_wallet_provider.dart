import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/services/notification_service.dart';
import '../core/utils/currency_formatter.dart';
import '../models/personal_expense.dart';
import 'app_providers.dart';
import 'settings_provider.dart';

class PersonalWalletState {
  const PersonalWalletState({
    this.expenses = const [],
    this.monthlyBudget = 0,
    this.includeApartmentShare = true,
    this.selectedMonth,
    this.isLoaded = false,
  });

  final List<PersonalExpense> expenses;
  final double monthlyBudget;
  final bool includeApartmentShare;
  final DateTime? selectedMonth;
  final bool isLoaded;

  DateTime get activeMonth {
    final m = selectedMonth ?? DateTime.now();
    return DateTime(m.year, m.month);
  }

  PersonalMonthAnalytics computeAnalytics({
    required double currentApartmentShare,
  }) {
    final target = activeMonth;
    final now = DateTime.now();
    final isCurrentMonth =
        target.year == now.year && target.month == now.month;

    final monthExpenses = expenses
        .where((e) => e.date.year == target.year && e.date.month == target.month)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    double privateSpent = 0;
    final categoryTotals = <PersonalCategory, double>{};
    for (final e in monthExpenses) {
      privateSpent += e.amount;
      categoryTotals[e.category] = (categoryTotals[e.category] ?? 0) + e.amount;
    }

    final aptShare = isCurrentMonth ? currentApartmentShare : 0.0;
    final effective =
        includeApartmentShare ? privateSpent + aptShare : privateSpent;
    final remaining = monthlyBudget - effective;

    final daysInMonth = DateTime(target.year, target.month + 1, 0).day;
    final daysLeft = isCurrentMonth
        ? (daysInMonth - now.day + 1).clamp(1, 31)
        : daysInMonth;
    final dailyAllowance =
        (monthlyBudget > 0 && remaining > 0) ? (remaining / daysLeft) : 0.0;

    return PersonalMonthAnalytics(
      privateSpent: privateSpent,
      apartmentShare: aptShare,
      includeApartmentShare: includeApartmentShare && isCurrentMonth,
      monthlyBudget: monthlyBudget,
      expenses: monthExpenses,
      categoryTotals: categoryTotals,
      dailyAllowanceRemaining: dailyAllowance,
    );
  }

  PersonalWalletState copyWith({
    List<PersonalExpense>? expenses,
    double? monthlyBudget,
    bool? includeApartmentShare,
    DateTime? selectedMonth,
    bool? isLoaded,
  }) {
    return PersonalWalletState(
      expenses: expenses ?? this.expenses,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      includeApartmentShare:
          includeApartmentShare ?? this.includeApartmentShare,
      selectedMonth: selectedMonth ?? this.selectedMonth,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }

  Map<String, dynamic> toJson() => {
        'monthlyBudget': monthlyBudget,
        'includeApartmentShare': includeApartmentShare,
        'expenses': expenses.map((e) => e.toJson()).toList(),
      };

  factory PersonalWalletState.fromJson(Map<String, dynamic> json) {
    final rawList = json['expenses'] as List? ?? const [];
    return PersonalWalletState(
      monthlyBudget: (json['monthlyBudget'] as num?)?.toDouble() ?? 0.0,
      includeApartmentShare: json['includeApartmentShare'] as bool? ?? true,
      expenses: rawList
          .whereType<Map<String, dynamic>>()
          .map(PersonalExpense.fromJson)
          .toList(),
      isLoaded: true,
    );
  }
}

class PersonalWalletNotifier extends Notifier<PersonalWalletState> {
  String get _uid => ref.read(authStateProvider).value?.uid ?? 'local_guest';
  String get _prefsKey => 'personal_wallet_v1_$_uid';

  @override
  PersonalWalletState build() {
    // Reload automatically whenever signed-in user changes.
    final uid = ref.watch(authStateProvider).value?.uid ?? 'local_guest';
    _loadWallet(uid);
    return const PersonalWalletState();
  }

  Future<void> _loadWallet(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'personal_wallet_v1_$uid';
    final raw = prefs.getString(key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        state = PersonalWalletState.fromJson(decoded);
      } catch (_) {
        state = state.copyWith(isLoaded: true);
      }
    } else {
      state = state.copyWith(isLoaded: true);
    }

    // Attempt private cloud pull from users/{uid} if Firebase is active.
    if (uid != 'local_guest' && ref.read(firebaseReadyProvider)) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        if (snap.exists && snap.data() != null) {
          final remote = PersonalWalletState.fromJson(snap.data()!);
          if (remote.expenses.length >= state.expenses.length) {
            state = remote;
            await prefs.setString(key, jsonEncode(state.toJson()));
          }
        }
      } catch (_) {
        // Gracefully falls back to local-first storage if users/{uid} rule isn't published.
      }
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = state.toJson();
    await prefs.setString(_prefsKey, jsonEncode(payload));

    final uid = _uid;
    if (uid != 'local_guest' && ref.read(firebaseReadyProvider)) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .set(payload, SetOptions(merge: true));
      } catch (_) {
        // Local persistence already succeeded.
      }
    }
  }

  void changeMonth(int deltaMonths) {
    final cur = state.activeMonth;
    state = state.copyWith(
      selectedMonth: DateTime(cur.year, cur.month + deltaMonths),
    );
  }

  Future<void> setMonthlyBudget(double budget) async {
    state = state.copyWith(monthlyBudget: budget < 0 ? 0 : budget);
    await _persist();
  }

  Future<void> toggleIncludeApartmentShare() async {
    state = state.copyWith(
      includeApartmentShare: !state.includeApartmentShare,
    );
    await _persist();
  }

  Future<void> addExpense({
    required String title,
    required double amount,
    required PersonalCategory category,
    required String note,
    required DateTime date,
    required String currency,
  }) async {
    final prevRatio = _currentBudgetRatio();

    final item = PersonalExpense(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title.trim(),
      amount: amount,
      category: category,
      note: note.trim(),
      date: date,
    );

    state = state.copyWith(expenses: [item, ...state.expenses]);
    await _persist();
    await _checkBudgetThresholdCrossing(
      previousRatio: prevRatio,
      currency: currency,
    );
  }

  Future<void> updateExpense(PersonalExpense updated) async {
    state = state.copyWith(
      expenses: state.expenses
          .map((e) => e.id == updated.id ? updated : e)
          .toList(),
    );
    await _persist();
  }

  Future<void> deleteExpense(String id) async {
    state = state.copyWith(
      expenses: state.expenses.where((e) => e.id != id).toList(),
    );
    await _persist();
  }

  Future<void> restoreExpense(PersonalExpense item) async {
    state = state.copyWith(expenses: [item, ...state.expenses]);
    await _persist();
  }

  double _currentBudgetRatio() {
    if (state.monthlyBudget <= 0) return 0;
    final uid = ref.read(authStateProvider).value?.uid ?? '';
    final aptShare =
        ref.read(splitReportProvider)?.summaryFor(uid)?.evenShare ?? 0.0;
    return state
        .computeAnalytics(currentApartmentShare: aptShare)
        .budgetUsageRatio;
  }

  Future<void> _checkBudgetThresholdCrossing({
    required double previousRatio,
    required String currency,
  }) async {
    final settings = ref.read(settingsProvider);
    if (!settings.notificationsEnabled || state.monthlyBudget <= 0) return;

    final newRatio = _currentBudgetRatio();
    final isAr = settings.isArabic;
    final budgetFmt = CurrencyFormatter.format(state.monthlyBudget, currency);

    if (previousRatio < 1.0 && newRatio >= 1.0) {
      await LocalNotificationService.instance.showPersonalBudgetAlert(
        id: 900100,
        title: isAr
            ? '⚠️ تجاوزت ميزانيتك الشخصية!'
            : '⚠️ Monthly Personal Budget Exceeded!',
        body: isAr
            ? 'تجاوزت مصاريفك هذا الشهر الحد المحدد ($budgetFmt).'
            : 'Your spending this month has crossed your $budgetFmt budget.',
        isArabic: isAr,
      );
    } else if (previousRatio < 0.8 && newRatio >= 0.8) {
      final pct = (newRatio * 100).round();
      await LocalNotificationService.instance.showPersonalBudgetAlert(
        id: 900080,
        title: isAr
            ? '🔔 وصلت إلى $pct% من ميزانيتك الشخصية'
            : '🔔 $pct% of Personal Budget Used',
        body: isAr
            ? 'اقتربت من سقف ميزانيتك الشهرية ($budgetFmt).'
            : 'Heads up — you are approaching your $budgetFmt monthly limit.',
        isArabic: isAr,
      );
    }
  }
}

final personalWalletProvider =
    NotifierProvider<PersonalWalletNotifier, PersonalWalletState>(
        PersonalWalletNotifier.new);
