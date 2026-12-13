import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/apartment_group.dart';
import '../../models/billing_period.dart';
import '../../providers/app_providers.dart';
import '../sheets/manage_period_sheet.dart';
import '../widgets/member_balance_tile.dart';

class SettlementsTab extends ConsumerWidget {
  const SettlementsTab({
    super.key,
    required this.group,
    required this.period,
    required this.currentUserId,
  });

  final ApartmentGroup group;
  final BillingPeriod period;
  final String currentUserId;

  Future<void> _confirmClosePeriod(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final s = AppStrings.of(context);
    final report = ref.read(splitReportProvider);
    if (report == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.closeAndSplit),
        content: Text(s.closePeriodConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.confirm),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(firestoreRepositoryProvider).closePeriod(
            groupId: group.id,
            periodId: period.id,
            finalTransfers: report.transfers,
          );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final report = ref.watch(splitReportProvider);
    final isLeader = group.isLeader(currentUserId);

    if (report == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        // Summary Banner
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _SplitStat(
                        label: s.totalSpent,
                        value: CurrencyFormatter.format(
                            report.totalExpenses, group.currency),
                      ),
                    ),
                    Expanded(
                      child: _SplitStat(
                        label: s.evenShare,
                        value: CurrencyFormatter.format(
                            report.evenShare, group.currency),
                        highlight: true,
                      ),
                    ),
                  ],
                ),
                if (isLeader) ...[
                  const SizedBox(height: 14),
                  if (period.isActive)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _confirmClosePeriod(context, ref),
                        icon: const Icon(Icons.lock_clock_rounded),
                        label: Text(s.closeAndSplit),
                      ),
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => ManagePeriodSheet.show(
                          context,
                          group: group,
                          currentPeriod: period,
                          isNewPeriod: true,
                        ),
                        icon: const Icon(Icons.add_circle_outline_rounded),
                        label: Text(s.startNewPeriod),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Smart Settlement Transfers
        Text(
          s.whoPaysWhom,
          style:
              theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),

        if (report.transfers.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.verified_rounded,
                      size: 40, color: AppColors.positive),
                  const SizedBox(height: 8),
                  Text(
                    s.everyoneEven,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          for (final t in report.transfers) ...[
            Card(
              color: t.isSettled
                  ? AppColors.positive.withValues(alpha: 0.08)
                  : null,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: (t.isSettled
                                ? AppColors.positive
                                : (t.isFromPool
                                    ? AppColors.warning
                                    : AppColors.secondary))
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        t.isSettled
                            ? Icons.check_circle_rounded
                            : (t.isFromPool
                                ? Icons.savings_rounded
                                : Icons.swap_horiz_rounded),
                        color: t.isSettled
                            ? AppColors.positive
                            : (t.isFromPool
                                ? AppColors.warning
                                : AppColors.secondary),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${t.fromName} ${t.isFromPool ? s.refunds : s.pays} ${t.toName}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              decoration: t.isSettled
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            CurrencyFormatter.format(t.amount, group.currency),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: t.isSettled
                                  ? AppColors.positive
                                  : theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.tonal(
                      onPressed: () => ref
                          .read(firestoreRepositoryProvider)
                          .toggleSettlement(
                            groupId: group.id,
                            periodId: period.id,
                            transfer: t,
                          ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 40),
                        backgroundColor: t.isSettled
                            ? AppColors.positive.withValues(alpha: 0.18)
                            : null,
                      ),
                      child: Text(
                        t.isSettled ? s.settled : s.markSettled,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: t.isSettled ? AppColors.positive : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],

        const SizedBox(height: 16),

        // Full Per-Member Breakdown
        Text(
          s.memberBreakdown,
          style:
              theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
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
      ],
    );
  }
}

class _SplitStat extends StatelessWidget {
  const _SplitStat({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: highlight ? theme.colorScheme.primary : null,
          ),
        ),
      ],
    );
  }
}
