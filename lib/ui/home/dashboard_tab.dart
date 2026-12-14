import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/apartment_group.dart';
import '../../models/billing_period.dart';
import '../../models/expense.dart';
import '../../providers/app_providers.dart';
import '../sheets/add_deposit_sheet.dart';
import '../sheets/add_expense_sheet.dart';
import '../sheets/expense_detail_sheet.dart';
import '../sheets/house_turns_sheet.dart';
import '../sheets/manage_period_sheet.dart';
import '../sheets/period_history_sheet.dart';
import '../sheets/split_guide_sheet.dart';
import '../widgets/balance_hero_card.dart';
import '../widgets/category_breakdown_card.dart';
import '../widgets/expense_tile.dart';
import '../widgets/member_balance_tile.dart';
import '../widgets/ux_feedback_widgets.dart';

class DashboardTab extends ConsumerWidget {
  const DashboardTab({
    super.key,
    required this.group,
    required this.period,
    required this.currentUserId,
  });

  final ApartmentGroup group;
  final BillingPeriod period;
  final String currentUserId;

  Future<void> _deleteExpenseWithUndo(
    BuildContext context,
    WidgetRef ref,
    Expense exp,
  ) async {
    final s = AppStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(firestoreRepositoryProvider);

    HapticFeedback.lightImpact();
    await repo.deleteExpense(
      groupId: group.id,
      periodId: period.id,
      expenseId: exp.id,
    );

    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('${s.itemDeleted}: ${exp.title}'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: s.undo,
          onPressed: () => repo.restoreExpense(
            groupId: group.id,
            periodId: period.id,
            expense: exp,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final report = ref.watch(splitReportProvider);
    final expenses = ref.watch(expensesProvider).value ?? const [];
    final isLeader = group.isLeader(currentUserId);

    if (report == null) {
      return const DashboardSkeleton();
    }

    final currentMember = group.members[currentUserId] ??
        GroupMember(
          uid: currentUserId,
          displayName: 'Member',
          email: '',
          role: isLeader ? 'leader' : 'member',
          joinedAt: DateTime.now(),
        );

    final recentExpenses = expenses.take(5).toList();
    final members = group.memberList;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 124),
      children: [
        if (period.isClosed) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.archive_rounded,
                    color: AppColors.warning, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.viewingClosedPeriod,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      ref.read(selectedPeriodIdProvider.notifier).select(null),
                  child: Text(s.backToActivePeriod),
                ),
              ],
            ),
          ),
        ],

        BalanceHeroCard(
          period: period,
          report: report,
          currency: group.currency,
          currentUserId: currentUserId,
        ),
        const SizedBox(height: 14),

        // Spacious Wrapping Quick Actions (Zero text truncation on any phone width!)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (isLeader && period.isActive)
              FilledButton.tonalIcon(
                onPressed: () => AddDepositSheet.show(
                  context,
                  group: group,
                  period: period,
                  leaderId: currentUserId,
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 44),
                ),
                icon: const Icon(Icons.savings_rounded, size: 18),
                label: Text(s.addMoney),
              ),
            if (isLeader && period.isActive)
              OutlinedButton.icon(
                onPressed: () => ManagePeriodSheet.show(
                  context,
                  group: group,
                  currentPeriod: period,
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 44),
                ),
                icon: const Icon(Icons.date_range_rounded, size: 18),
                label: Text(s.periodSettings),
              ),
            if (isLeader && period.isClosed)
              FilledButton.tonalIcon(
                onPressed: () => ManagePeriodSheet.show(
                  context,
                  group: group,
                  currentPeriod: period,
                  isNewPeriod: true,
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 44),
                ),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: Text(s.startNewPeriod),
              ),
            OutlinedButton.icon(
              onPressed: () => PeriodHistorySheet.show(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 44),
              ),
              icon: const Icon(Icons.history_rounded, size: 18),
              label: Text(s.periodHistory),
            ),
            OutlinedButton.icon(
              onPressed: () => HouseTurnsSheet.show(
                context,
                groupId: group.id,
                currentMember: currentMember,
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 44),
              ),
              icon: Badge(
                isLabelVisible: group.chores.isNotEmpty,
                label: Text('${group.chores.length}'),
                child: const Icon(Icons.published_with_changes_rounded,
                    size: 18),
              ),
              label: Text(s.houseTurns),
            ),
          ],
        ),

        // Category Spending Analytics Card
        if (report.totalExpenses > 0) ...[
          const SizedBox(height: 16),
          CategoryBreakdownCard(
            categoryTotals: report.categoryTotals,
            totalExpenses: report.totalExpenses,
            currency: group.currency,
          ),
        ],

        // Active House Chores Summary Banner
        if (group.chores.isNotEmpty && members.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => HouseTurnsSheet.show(
                context,
                groupId: group.id,
                currentMember: currentMember,
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color:
                            theme.colorScheme.secondary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.autorenew_rounded,
                        color: theme.colorScheme.secondary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.houseTurns,
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            group.chores
                                .take(2)
                                .map((c) =>
                                    '${c.title}: ${members[c.currentTurnIndex % members.length].displayName}')
                                .join('  •  '),
                            softWrap: true,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          ),
        ],

        const SizedBox(height: 20),

        // Roommates Header + "How Split Works" Explainer Button
        Row(
          children: [
            Expanded(
              child: Text(
                '${s.roommates} (${report.memberSummaries.length})',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            TextButton.icon(
              onPressed: () => SplitGuideSheet.show(
                context,
                currency: group.currency,
              ),
              icon: const Icon(Icons.help_outline_rounded, size: 17),
              label: Text(
                s.isArabic ? 'شرح الحسبة' : 'How it works',
                style: const TextStyle(fontSize: 12.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final summary in report.memberSummaries) ...[
          MemberBalanceTile(
            summary: summary,
            currency: group.currency,
            isCurrentUser: summary.member.uid == currentUserId,
          ),
          const SizedBox(height: 8),
        ],

        const SizedBox(height: 14),

        // Recent Expenses (Tap ANY expense to open the full ExpenseDetailSheet!)
        Text(
          s.recentActivity,
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        if (recentExpenses.isEmpty)
          EmptyStateCard(
            icon: Icons.receipt_long_rounded,
            title: s.noExpensesYet,
            subtitle: s.noExpensesSubtitle,
            actionLabel: period.isActive ? s.addExpense : null,
            onAction: period.isActive
                ? () => AddExpenseSheet.show(
                      context,
                      group: group,
                      period: period,
                      currentMember: currentMember,
                    )
                : null,
          )
        else
          for (final exp in recentExpenses) ...[
            ExpenseTile(
              expense: exp,
              currency: group.currency,
              totalMemberCount: members.length,
              onTap: () {
                final canModify = period.isActive &&
                    (isLeader || exp.paidById == currentUserId);
                ExpenseDetailSheet.show(
                  context,
                  expense: exp,
                  group: group,
                  period: period,
                  currentMember: currentMember,
                  canModify: canModify,
                  onDelete: canModify
                      ? () => _deleteExpenseWithUndo(context, ref, exp)
                      : null,
                );
              },
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}
