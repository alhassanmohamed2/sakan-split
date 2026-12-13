import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/apartment_group.dart';
import '../../models/billing_period.dart';
import '../../providers/app_providers.dart';
import '../sheets/add_deposit_sheet.dart';
import '../sheets/manage_period_sheet.dart';
import '../sheets/period_history_sheet.dart';
import '../widgets/balance_hero_card.dart';
import '../widgets/expense_tile.dart';
import '../widgets/member_balance_tile.dart';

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final report = ref.watch(splitReportProvider);
    final expenses = ref.watch(expensesProvider).value ?? const [];
    final isLeader = group.isLeader(currentUserId);

    if (report == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final recentExpenses = expenses.take(5).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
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
        const SizedBox(height: 16),

        // Quick Actions Bar (Leader gets Add Pool Money + Manage Period; everyone gets History)
        Row(
          children: [
            if (isLeader && period.isActive) ...[
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => AddDepositSheet.show(
                    context,
                    group: group,
                    period: period,
                    leaderId: currentUserId,
                  ),
                  icon: const Icon(Icons.savings_rounded, size: 18),
                  label: Text(
                    s.addMoney,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: () => ManagePeriodSheet.show(
                  context,
                  group: group,
                  currentPeriod: period,
                ),
                icon: const Icon(Icons.date_range_rounded),
                tooltip: s.periodSettings,
              ),
              const SizedBox(width: 8),
            ],
            if (isLeader && period.isClosed) ...[
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => ManagePeriodSheet.show(
                    context,
                    group: group,
                    currentPeriod: period,
                    isNewPeriod: true,
                  ),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                  label: Text(s.startNewPeriod),
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (!isLeader)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => PeriodHistorySheet.show(context),
                  icon: const Icon(Icons.history_rounded, size: 18),
                  label: Text(s.periodHistory),
                ),
              )
            else
              IconButton.filledTonal(
                onPressed: () => PeriodHistorySheet.show(context),
                icon: const Icon(Icons.history_rounded),
                tooltip: s.periodHistory,
              ),
          ],
        ),
        const SizedBox(height: 22),

        // Roommates Balance Summary
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${s.roommates} (${report.memberSummaries.length})',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final summary in report.memberSummaries) ...[
          MemberBalanceTile(
            summary: summary,
            currency: group.currency,
            isCurrentUser: summary.member.uid == currentUserId,
          ),
          const SizedBox(height: 8),
        ],

        const SizedBox(height: 14),

        // Recent Expenses
        Text(
          s.recentActivity,
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        if (recentExpenses.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.receipt_long_rounded,
                      size: 36, color: theme.colorScheme.outline),
                  const SizedBox(height: 8),
                  Text(
                    s.noExpensesYet,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          for (final exp in recentExpenses) ...[
            ExpenseTile(
              expense: exp,
              currency: group.currency,
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}
