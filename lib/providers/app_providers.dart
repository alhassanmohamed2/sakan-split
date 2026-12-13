import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/split_engine.dart';
import '../data/auth_repository.dart';
import '../data/firestore_repository.dart';
import '../models/apartment_group.dart';
import '../models/billing_period.dart';
import '../models/expense.dart';
import '../models/pool_deposit.dart';
import '../models/settlement.dart';
import '../models/shopping_item.dart';
import 'settings_provider.dart';

final firebaseReadyProvider = Provider<bool>((ref) => false);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(FirebaseAuth.instance);
});

final firestoreRepositoryProvider = Provider<FirestoreRepository>((ref) {
  return FirestoreRepository(FirebaseFirestore.instance);
});

final authStateProvider = StreamProvider<User?>((ref) {
  final ready = ref.watch(firebaseReadyProvider);
  if (!ready) return Stream.value(null);
  return ref.watch(authRepositoryProvider).authStateChanges();
});

final userGroupsProvider = StreamProvider<List<ApartmentGroup>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(const []);
  return ref.watch(firestoreRepositoryProvider).watchUserGroups(user.uid);
});

final activeGroupProvider = Provider<ApartmentGroup?>((ref) {
  final groups = ref.watch(userGroupsProvider).value ?? const [];
  if (groups.isEmpty) return null;
  final selectedId = ref.watch(settingsProvider).selectedGroupId;
  if (selectedId != null) {
    for (final g in groups) {
      if (g.id == selectedId) return g;
    }
  }
  return groups.first;
});

final periodsProvider = StreamProvider<List<BillingPeriod>>((ref) {
  final group = ref.watch(activeGroupProvider);
  if (group == null) return Stream.value(const []);
  return ref.watch(firestoreRepositoryProvider).watchPeriods(group.id);
});

class SelectedPeriodNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? periodId) => state = periodId;
}

final selectedPeriodIdProvider =
    NotifierProvider<SelectedPeriodNotifier, String?>(
        SelectedPeriodNotifier.new);

final activePeriodProvider = Provider<BillingPeriod?>((ref) {
  final group = ref.watch(activeGroupProvider);
  final periods = ref.watch(periodsProvider).value ?? const [];
  if (periods.isEmpty) return null;

  final manualId = ref.watch(selectedPeriodIdProvider);
  if (manualId != null) {
    for (final p in periods) {
      if (p.id == manualId) return p;
    }
  }
  if (group?.activePeriodId != null) {
    for (final p in periods) {
      if (p.id == group!.activePeriodId) return p;
    }
  }
  return periods.first;
});

final depositsProvider = StreamProvider<List<PoolDeposit>>((ref) {
  final group = ref.watch(activeGroupProvider);
  final period = ref.watch(activePeriodProvider);
  if (group == null || period == null) return Stream.value(const []);
  return ref
      .watch(firestoreRepositoryProvider)
      .watchDeposits(group.id, period.id);
});

final expensesProvider = StreamProvider<List<Expense>>((ref) {
  final group = ref.watch(activeGroupProvider);
  final period = ref.watch(activePeriodProvider);
  if (group == null || period == null) return Stream.value(const []);
  return ref
      .watch(firestoreRepositoryProvider)
      .watchExpenses(group.id, period.id);
});

final settlementsProvider = StreamProvider<List<SettlementTransfer>>((ref) {
  final group = ref.watch(activeGroupProvider);
  final period = ref.watch(activePeriodProvider);
  if (group == null || period == null) return Stream.value(const []);
  return ref
      .watch(firestoreRepositoryProvider)
      .watchSettlements(group.id, period.id);
});

final shoppingListProvider = StreamProvider<List<ShoppingItem>>((ref) {
  final group = ref.watch(activeGroupProvider);
  if (group == null) return Stream.value(const []);
  return ref.watch(firestoreRepositoryProvider).watchShoppingList(group.id);
});

final splitReportProvider = Provider<PeriodSplitReport?>((ref) {
  final group = ref.watch(activeGroupProvider);
  final period = ref.watch(activePeriodProvider);
  if (group == null || period == null) return null;

  final deposits = ref.watch(depositsProvider).value ?? const [];
  final expenses = ref.watch(expensesProvider).value ?? const [];
  final saved = ref.watch(settlementsProvider).value ?? const [];
  final isArabic = ref.watch(settingsProvider).isArabic;

  final savedMap = {for (final s in saved) s.id: s};

  return SplitEngine.calculate(
    members: group.memberList,
    deposits: deposits,
    expenses: expenses,
    savedSettlements: savedMap,
    poolLabel: isArabic ? 'صندوق الشقة' : 'Shared Pool',
  );
});
