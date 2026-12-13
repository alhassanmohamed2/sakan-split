import '../../models/apartment_group.dart';
import '../../models/expense.dart';
import '../../models/pool_deposit.dart';
import '../../models/settlement.dart';

class MemberSplitSummary {
  const MemberSplitSummary({
    required this.member,
    required this.poolDeposited,
    required this.outOfPocketPaid,
    required this.poolSpentByMember,
    required this.evenShare,
  });

  final GroupMember member;
  final double poolDeposited;
  final double outOfPocketPaid;
  final double poolSpentByMember;

  /// This member's computed share of expenses (equals period average when all
  /// expenses are split across everyone; adjusts accurately if specific
  /// expenses only include a subset of roommates).
  final double evenShare;

  double get totalContributed => _round2(poolDeposited + outOfPocketPaid);

  /// Positive = member should receive money back.
  /// Negative = member owes money.
  double get netBalance => _round2(totalContributed - evenShare);
}

class PeriodSplitReport {
  const PeriodSplitReport({
    required this.totalPoolDeposited,
    required this.totalPoolSpent,
    required this.totalOutOfPocket,
    required this.totalExpenses,
    required this.remainingPoolCash,
    required this.evenShare,
    required this.memberSummaries,
    required this.transfers,
    required this.categoryTotals,
  });

  final double totalPoolDeposited;
  final double totalPoolSpent;
  final double totalOutOfPocket;
  final double totalExpenses;
  final double remainingPoolCash;

  /// Average share per roommate across the entire period (`totalExpenses / N`).
  final double evenShare;
  final List<MemberSplitSummary> memberSummaries;
  final List<SettlementTransfer> transfers;
  final Map<ExpenseCategory, double> categoryTotals;

  MemberSplitSummary? summaryFor(String uid) {
    for (final s in memberSummaries) {
      if (s.member.uid == uid) return s;
    }
    return null;
  }
}

class SplitEngine {
  const SplitEngine._();

  static PeriodSplitReport calculate({
    required List<GroupMember> members,
    required List<PoolDeposit> deposits,
    required List<Expense> expenses,
    Map<String, SettlementTransfer> savedSettlements = const {},
    String poolLabel = 'Shared Pool',
  }) {
    final memberUidSet = {for (final m in members) m.uid};
    final poolDepositsByUser = <String, double>{};
    final outOfPocketByUser = <String, double>{};
    final poolSpentByUser = <String, double>{};
    final shareByUser = <String, double>{};
    final categoryTotals = <ExpenseCategory, double>{};

    double totalPoolDeposited = 0;
    for (final d in deposits) {
      totalPoolDeposited += d.amount;
      poolDepositsByUser[d.contributorId] =
          (poolDepositsByUser[d.contributorId] ?? 0) + d.amount;
    }

    double totalPoolSpent = 0;
    double totalOutOfPocket = 0;
    for (final e in expenses) {
      categoryTotals[e.category] = (categoryTotals[e.category] ?? 0) + e.amount;
      if (e.isFromPool) {
        totalPoolSpent += e.amount;
        poolSpentByUser[e.paidById] =
            (poolSpentByUser[e.paidById] ?? 0) + e.amount;
      } else {
        totalOutOfPocket += e.amount;
        outOfPocketByUser[e.paidById] =
            (outOfPocketByUser[e.paidById] ?? 0) + e.amount;
      }

      // Determine which roommates share this expense.
      final validParticipants = e.participantIds
          .where(memberUidSet.contains)
          .toList(growable: false);
      final targets = validParticipants.isNotEmpty
          ? validParticipants
          : members.map((m) => m.uid).toList(growable: false);

      if (targets.isNotEmpty) {
        final perTarget = e.amount / targets.length;
        for (final uid in targets) {
          shareByUser[uid] = (shareByUser[uid] ?? 0) + perTarget;
        }
      }
    }

    final totalExpenses = _round2(totalPoolSpent + totalOutOfPocket);
    final remainingPoolCash = _round2(totalPoolDeposited - totalPoolSpent);
    final memberCount = members.length;
    final avgEvenShare =
        memberCount > 0 ? _round2(totalExpenses / memberCount) : 0.0;

    final summaries = members.map((m) {
      return MemberSplitSummary(
        member: m,
        poolDeposited: _round2(poolDepositsByUser[m.uid] ?? 0),
        outOfPocketPaid: _round2(outOfPocketByUser[m.uid] ?? 0),
        poolSpentByMember: _round2(poolSpentByUser[m.uid] ?? 0),
        evenShare: _round2(shareByUser[m.uid] ?? 0),
      );
    }).toList();

    final transfers = _computeMinimumTransfers(
      summaries: summaries,
      remainingPoolCash: remainingPoolCash,
      savedSettlements: savedSettlements,
      poolLabel: poolLabel,
    );

    return PeriodSplitReport(
      totalPoolDeposited: _round2(totalPoolDeposited),
      totalPoolSpent: _round2(totalPoolSpent),
      totalOutOfPocket: _round2(totalOutOfPocket),
      totalExpenses: totalExpenses,
      remainingPoolCash: remainingPoolCash,
      evenShare: avgEvenShare,
      memberSummaries: summaries,
      transfers: transfers,
      categoryTotals: categoryTotals,
    );
  }

  static List<SettlementTransfer> _computeMinimumTransfers({
    required List<MemberSplitSummary> summaries,
    required double remainingPoolCash,
    required Map<String, SettlementTransfer> savedSettlements,
    required String poolLabel,
  }) {
    final debtors = <_LedgerParty>[];
    final creditors = <_LedgerParty>[];

    if (remainingPoolCash > 0.01) {
      debtors.add(_LedgerParty(
        id: SettlementTransfer.poolEntityId,
        name: poolLabel,
        amount: remainingPoolCash,
      ));
    } else if (remainingPoolCash < -0.01) {
      creditors.add(_LedgerParty(
        id: SettlementTransfer.poolEntityId,
        name: poolLabel,
        amount: -remainingPoolCash,
      ));
    }

    for (final s in summaries) {
      if (s.netBalance > 0.01) {
        creditors.add(_LedgerParty(
          id: s.member.uid,
          name: s.member.displayName,
          amount: s.netBalance,
        ));
      } else if (s.netBalance < -0.01) {
        debtors.add(_LedgerParty(
          id: s.member.uid,
          name: s.member.displayName,
          amount: -s.netBalance,
        ));
      }
    }

    debtors.sort((a, b) {
      if (a.id == SettlementTransfer.poolEntityId) return -1;
      if (b.id == SettlementTransfer.poolEntityId) return 1;
      return b.amount.compareTo(a.amount);
    });
    creditors.sort((a, b) => b.amount.compareTo(a.amount));

    final result = <SettlementTransfer>[];
    int i = 0;
    int j = 0;

    while (i < debtors.length && j < creditors.length) {
      final debtor = debtors[i];
      final creditor = creditors[j];
      final transferAmount = _round2(
          debtor.amount < creditor.amount ? debtor.amount : creditor.amount);

      if (transferAmount >= 0.01) {
        final id = '${debtor.id}__${creditor.id}';
        final saved = savedSettlements[id];
        result.add(SettlementTransfer(
          id: id,
          fromId: debtor.id,
          fromName: debtor.name,
          toId: creditor.id,
          toName: creditor.name,
          amount: transferAmount,
          isSettled: saved?.isSettled ?? false,
          settledAt: saved?.settledAt,
        ));
      }

      debtor.amount = _round2(debtor.amount - transferAmount);
      creditor.amount = _round2(creditor.amount - transferAmount);

      if (debtor.amount < 0.01) i++;
      if (creditor.amount < 0.01) j++;
    }

    return result;
  }
}

class _LedgerParty {
  _LedgerParty({
    required this.id,
    required this.name,
    required this.amount,
  });

  final String id;
  final String name;
  double amount;
}

double _round2(double value) => (value * 100).roundToDouble() / 100;
