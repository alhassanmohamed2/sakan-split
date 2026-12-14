import 'package:flutter_test/flutter_test.dart';
import 'package:sakan_split/models/app_notification.dart';
import 'package:sakan_split/models/personal_expense.dart';
import 'package:sakan_split/providers/personal_wallet_provider.dart';

void main() {
  group('PersonalWalletState & Analytics', () {
    test('combines private spending with apartment share when enabled', () {
      final now = DateTime.now();
      final state = PersonalWalletState(
        monthlyBudget: 5000,
        includeApartmentShare: true,
        selectedMonth: DateTime(now.year, now.month),
        isLoaded: true,
        expenses: [
          PersonalExpense(
            id: 'p1',
            title: 'Coffee',
            amount: 150,
            category: PersonalCategory.foodAndCoffee,
            note: '',
            date: now,
          ),
          PersonalExpense(
            id: 'p2',
            title: 'Uber',
            amount: 350,
            category: PersonalCategory.transport,
            note: '',
            date: now,
          ),
          // Previous month expense should be excluded from current month total
          PersonalExpense(
            id: 'p_old',
            title: 'Old Jacket',
            amount: 1200,
            category: PersonalCategory.shopping,
            note: '',
            date: DateTime(now.year, now.month - 1, 10),
          ),
        ],
      );

      final analytics = state.computeAnalytics(currentApartmentShare: 1500);

      expect(analytics.privateSpent, 500);
      expect(analytics.apartmentShare, 1500);
      expect(analytics.effectiveTotal, 2000);
      expect(analytics.remainingBudget, 3000);
      expect(analytics.budgetUsageRatio, closeTo(0.4, 0.001));
      expect(analytics.expenses.length, 2);
      expect(analytics.dailyAllowanceRemaining, greaterThan(0));

      // Disable including apartment share -> only private spending counted
      final privateOnly = state
          .copyWith(includeApartmentShare: false)
          .computeAnalytics(currentApartmentShare: 1500);
      expect(privateOnly.effectiveTotal, 500);
      expect(privateOnly.remainingBudget, 4500);
    });

    test('JSON round-trip preserves all personal wallet fields', () {
      final now = DateTime(2026, 12, 14, 13, 30);
      final original = PersonalWalletState(
        monthlyBudget: 4000,
        includeApartmentShare: false,
        isLoaded: true,
        expenses: [
          PersonalExpense(
            id: '1',
            title: 'Gym Membership',
            amount: 800,
            category: PersonalCategory.healthAndGym,
            note: 'Monthly pass',
            date: now,
          ),
        ],
      );

      final restored = PersonalWalletState.fromJson(original.toJson());
      expect(restored.monthlyBudget, 4000);
      expect(restored.includeApartmentShare, isFalse);
      expect(restored.expenses.length, 1);
      expect(restored.expenses.first.title, 'Gym Membership');
      expect(restored.expenses.first.category, PersonalCategory.healthAndGym);
    });
  });

  group('AppNotification model', () {
    test('bilingual localization and directed nudge targeting work accurately',
        () {
      final nudge = AppNotification(
        id: 'n1',
        type: NotificationType.gentleNudge,
        titleEn: 'Friendly Reminder',
        titleAr: 'تذكير لطيف',
        bodyEn: 'Please settle 250 EGP',
        bodyAr: 'يرجى تصفية 250 ج.م',
        actorId: 'u_leader',
        actorName: 'Alhassan',
        targetUserId: 'u_omar',
        createdAt: DateTime(2026, 12, 14),
      );

      expect(nudge.title(false), 'Friendly Reminder');
      expect(nudge.title(true), 'تذكير لطيف');
      expect(nudge.isDirectedAt('u_omar'), isTrue);
      expect(nudge.isDirectedAt('u_sami'), isFalse);
      expect(nudge.isRelevantTo('u_omar'), isTrue);
      expect(nudge.isRelevantTo('u_leader'), isTrue);
      expect(nudge.isRelevantTo('u_sami'), isFalse);
    });
  });
}
