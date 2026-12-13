import 'package:flutter_test/flutter_test.dart';
import 'package:sakan_split/core/services/split_engine.dart';
import 'package:sakan_split/models/apartment_group.dart';
import 'package:sakan_split/models/expense.dart';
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

      // Pool should refund 100 to each of the 3 members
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

      expect(report.summaryFor('u1')!.netBalance, 1000); // Ali
      expect(report.summaryFor('u2')!.netBalance, -200); // Omar
      expect(report.summaryFor('u3')!.netBalance, -500); // Sami

      // Sum of transfers to Ali should equal 1000 (300 from pool + 500 Sami + 200 Omar)
      final totalToAli = report.transfers
          .where((t) => t.toId == 'u1')
          .fold<double>(0, (sum, t) => sum + t.amount);
      expect(totalToAli, 1000);
      expect(report.transfers.length, 3);
    });

    test('pure out-of-pocket expenses with zero pool deposits', () {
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
      ];

      final report = SplitEngine.calculate(
        members: members,
        deposits: const [],
        expenses: expenses,
      );

      expect(report.evenShare, 300);
      expect(report.remainingPoolCash, 0);
      expect(report.transfers.length, 2);
      expect(report.transfers.every((t) => t.toId == 'u1' && t.amount == 300),
          isTrue);
    });
  });
}
