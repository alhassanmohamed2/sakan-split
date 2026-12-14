import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/split_engine.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/settlement_share_formatter.dart';
import '../../models/apartment_group.dart';
import '../../models/billing_period.dart';
import '../../models/settlement.dart';
import '../../providers/app_providers.dart';
import '../sheets/manage_period_sheet.dart';
import '../sheets/split_guide_sheet.dart';
import '../widgets/member_balance_tile.dart';
import '../widgets/ux_feedback_widgets.dart';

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

  String get _actorName =>
      group.members[currentUserId]?.displayName ?? 'Member';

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
      HapticFeedback.mediumImpact();
      await ref.read(firestoreRepositoryProvider).closePeriod(
            groupId: group.id,
            periodId: period.id,
            periodTitle: period.title,
            actorId: currentUserId,
            actorName: _actorName,
            finalTransfers: report.transfers,
          );
    }
  }

  void _copySettlementReport(
    BuildContext context,
    PeriodSplitReport report,
  ) {
    final s = AppStrings.of(context);
    final text = SettlementShareFormatter.formatReport(
      group: group,
      period: period,
      report: report,
      isArabic: s.isArabic,
    );
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.summaryCopied),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _nudgeRoommate(
    BuildContext context,
    WidgetRef ref,
    SettlementTransfer transfer,
  ) async {
    final s = AppStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    HapticFeedback.lightImpact();
    await ref.read(firestoreRepositoryProvider).sendGentleNudge(
          groupId: group.id,
          currency: group.currency,
          senderId: currentUserId,
          senderName: _actorName,
          transfer: transfer,
        );
    messenger.showSnackBar(
      SnackBar(
        content: Text(s.nudgeSent),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final report = ref.watch(splitReportProvider);
    final isLeader = group.isLeader(currentUserId);

    if (report == null) {
      return const DashboardSkeleton();
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        // Summary Banner + Actions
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
                        amount: report.totalExpenses,
                        currency: group.currency,
                      ),
                    ),
                    Expanded(
                      child: _SplitStat(
                        label: s.evenShare,
                        amount: report.evenShare,
                        currency: group.currency,
                        highlight: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _copySettlementReport(context, report),
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: Text(s.copySummary),
                  ),
                ),
                if (isLeader) ...[
                  const SizedBox(height: 10),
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
                    if (!t.isSettled && t.fromId != currentUserId)
                      IconButton(
                        onPressed: () => _nudgeRoommate(context, ref, t),
                        icon: const Icon(Icons.waving_hand_rounded,
                            size: 19, color: AppColors.warning),
                        tooltip: s.sendNudge,
                      ),
                    FilledButton.tonal(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        ref.read(firestoreRepositoryProvider).toggleSettlement(
                              groupId: group.id,
                              periodId: period.id,
                              currency: group.currency,
                              actorId: currentUserId,
                              actorName: _actorName,
                              transfer: t,
                            );
                      },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 42),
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

        // Full Per-Member Breakdown + Explainer Button
        Row(
          children: [
            Expanded(
              child: Text(
                s.memberBreakdown,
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
      ],
    );
  }
}

class _SplitStat extends StatelessWidget {
  const _SplitStat({
    required this.label,
    required this.amount,
    required this.currency,
    this.highlight = false,
  });

  final String label;
  final double amount;
  final String currency;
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
        AnimatedCurrencyText(
          amount: amount,
          currency: currency,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: highlight ? theme.colorScheme.primary : null,
          ),
        ),
      ],
    );
  }
}
