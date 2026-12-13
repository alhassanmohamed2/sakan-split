import 'package:flutter_test/flutter_test.dart';
import 'package:sakan_split/core/services/split_engine.dart';
import 'package:sakan_split/core/utils/settlement_share_formatter.dart';
import 'package:sakan_split/models/apartment_group.dart';
import 'package:sakan_split/models/billing_period.dart';
import 'package:sakan_split/models/expense.dart';
import 'package:sakan_split/models/house_chore.dart';
import 'package:sakan_split/models/pool_deposit.dart';
import 'package:sakan_split/models/settlement.dart';

void main() {
  final now = DateTime(2026, 12, 1);

  final ali = GroupMember(
    uid: 'u1',
    displayName: 'Ali',
    email: 'ali@test.com',
    role: 'leader',
    joinedAt: now,
  );
  final omar = GroupMember(
    uid: 'u2',
    displayName: 'Omar',
    email: 'omar@test.com',
    role: 'member',
    joinedAt: now,
  );
  final sami = GroupMember(
    uid: 'u3',
    displayName: 'Sami',
    email: 'sami@test.com',
    role: 'member',
    joinedAt: now,
  );
  final members = [ali, omar, sami];

  group('SplitEngine', () {
    test('equal pool deposits with leftover pool cash refunds everyone evenly',
        () {
      final deposits = [
        for (final m in members)
          PoolDeposit(
            id: 'd_${m.uid}',
            amount: 500,
            contributorId: m.uid,
            contributorName: m.displayName,
            note: 'Monthly pool',
            addedById: ali.uid,
            createdAt: now,
          ),
      ];
      final expenses = [
        Expense(
          id: 'e1',
          title: 'Groceries',
          amount: 1200,
          category: ExpenseCategory.groceries,
          paymentSource: PaymentSource.pool,
          paidById: omar.uid,
          paidByName: omar.displayName,
          note: '',
          date: now,
          createdAt: now,
        ),
      ];

      final report = SplitEngine.calculate(
        members: members,
        deposits: deposits,
        expenses: expenses,
      );

      expect(report.totalPoolDeposited, 1500);
      expect(report.totalPoolSpent, 1200);
      expect(report.remainingPoolCash, 300);
      expect(report.evenShare, 400);

      for (final s in report.memberSummaries) {
        expect(s.netBalance, 100);
      }

      expect(report.transfers.length, 3);
      for (final t in report.transfers) {
        expect(t.fromId, SettlementTransfer.poolEntityId);
        expect(t.amount, 100);
      }
    });

    test('mixed leader pool deposit + member out-of-pocket splits accurately',
        () {
      final deposits = [
        PoolDeposit(
          id: 'd1',
          amount: 1500,
          contributorId: ali.uid,
          contributorName: ali.displayName,
          note: 'Leader upfront',
          addedById: ali.uid,
          createdAt: now,
        ),
      ];
      final expenses = [
        Expense(
          id: 'e1',
          title: 'Utilities',
          amount: 1200,
          category: ExpenseCategory.utilities,
          paymentSource: PaymentSource.pool,
          paidById: ali.uid,
          paidByName: ali.displayName,
          note: '',
          date: now,
          createdAt: now,
        ),
        Expense(
          id: 'e2',
          title: 'Internet',
          amount: 300,
          category: ExpenseCategory.internet,
          paymentSource: PaymentSource.outOfPocket,
          paidById: omar.uid,
          paidByName: omar.displayName,
          note: '',
          date: now,
          createdAt: now,
        ),
      ];

      final report = SplitEngine.calculate(
        members: members,
        deposits: deposits,
        expenses: expenses,
      );

      expect(report.totalExpenses, 1500);
      expect(report.evenShare, 500);
      expect(report.remainingPoolCash, 300);

      expect(report.summaryFor('u1')!.netBalance, 1000);
      expect(report.summaryFor('u2')!.netBalance, -200);
      expect(report.summaryFor('u3')!.netBalance, -500);

      final totalToAli = report.transfers
          .where((t) => t.toId == 'u1')
          .fold<double>(0, (sum, t) => sum + t.amount);
      expect(totalToAli, 1000);
      expect(report.transfers.length, 3);
    });

    test('custom participantIds charges only selected roommates', () {
      final expenses = [
        Expense(
          id: 'e1',
          title: 'Rent',
          amount: 900,
          category: ExpenseCategory.rent,
          paymentSource: PaymentSource.outOfPocket,
          paidById: ali.uid,
          paidByName: ali.displayName,
          note: '',
          date: now,
          createdAt: now,
        ),
        Expense(
          id: 'e2',
          title: 'Late-night pizza (Ali & Omar only)',
          amount: 200,
          category: ExpenseCategory.food,
          paymentSource: PaymentSource.outOfPocket,
          paidById: omar.uid,
          paidByName: omar.displayName,
          note: '',
          date: now,
          createdAt: now,
          participantIds: const ['u1', 'u2'],
        ),
      ];

      final report = SplitEngine.calculate(
        members: members,
        deposits: const [],
        expenses: expenses,
      );

      // Ali share = 300 + 100 = 400; paid 900 -> net +500
      // Omar share = 300 + 100 = 400; paid 200 -> net -200
      // Sami share = 300 + 0   = 300; paid 0   -> net -300
      expect(report.summaryFor('u1')!.evenShare, 400);
      expect(report.summaryFor('u2')!.evenShare, 400);
      expect(report.summaryFor('u3')!.evenShare, 300);

      expect(report.summaryFor('u1')!.netBalance, 500);
      expect(report.summaryFor('u2')!.netBalance, -200);
      expect(report.summaryFor('u3')!.netBalance, -300);
    });

    test('overdrawn pool (negative remainingPoolCash) replenishes pool cleanly',
        () {
      final expenses = [
        Expense(
          id: 'e1',
          title: 'Electricity',
          amount: 600,
          category: ExpenseCategory.utilities,
          paymentSource: PaymentSource.pool,
          paidById: ali.uid,
          paidByName: ali.displayName,
          note: '',
          date: now,
          createdAt: now,
        ),
      ];

      final report = SplitEngine.calculate(
        members: members,
        deposits: const [],
        expenses: expenses,
      );

      expect(report.remainingPoolCash, -600);
      expect(report.transfers.length, 3);
      expect(
        report.transfers.every(
            (t) => t.toId == SettlementTransfer.poolEntityId && t.amount == 200),
        isTrue,
      );
    });
  });

  group('HouseChore & ShareFormatter', () {
    test('HouseChore rotates wraparound across roommates', () {
      const chore = HouseChore(
        id: 'c1',
        title: 'Trash',
        currentTurnIndex: 2,
        completedCount: 4,
      );
      final next = chore.rotate(memberCount: 3, completedByName: 'Sami');
      expect(next.currentTurnIndex, 0);
      expect(next.completedCount, 5);
      expect(next.lastCompletedBy, 'Sami');
    });

    test('SettlementShareFormatter outputs clean English and Arabic summaries',
        () {
      final group = ApartmentGroup(
        id: 'g1',
        name: 'Maadi Apt 4B',
        currency: 'EGP',
        inviteCode: 'ABC123',
        leaderId: ali.uid,
        memberIds: ['u1', 'u2', 'u3'],
        members: {'u1': ali, 'u2': omar, 'u3': sami},
        createdAt: now,
      );
      final period = BillingPeriod(
        id: 'p1',
        title: 'December 2026',
        startDate: now,
        endDate: DateTime(2026, 12, 31),
        status: PeriodStatus.active,
        createdAt: now,
      );
      final report = SplitEngine.calculate(
        members: members,
        deposits: const [],
        expenses: [
          Expense(
            id: 'e1',
            title: 'Internet',
            amount: 600,
            category: ExpenseCategory.internet,
            paymentSource: PaymentSource.outOfPocket,
            paidById: ali.uid,
            paidByName: ali.displayName,
            note: '',
            date: now,
            createdAt: now,
          ),
        ],
      );

      final enText = SettlementShareFormatter.formatReport(
        group: group,
        period: period,
        report: report,
        isArabic: false,
      );
      final arText = SettlementShareFormatter.formatReport(
        group: group,
        period: period,
        report: report,
        isArabic: true,
      );

      expect(enText, contains('Maadi Apt 4B'));
      expect(enText, contains('600 EGP'));
      expect(arText, contains('ملخص مصاريف'));
      expect(arText, contains('600 EGP'));
    });
  });
}
