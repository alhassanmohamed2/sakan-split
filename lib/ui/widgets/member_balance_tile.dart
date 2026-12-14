import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/split_engine.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../sheets/split_guide_sheet.dart';

class MemberBalanceTile extends StatelessWidget {
  const MemberBalanceTile({
    super.key,
    required this.summary,
    required this.currency,
    required this.isCurrentUser,
  });

  final MemberSplitSummary summary;
  final String currency;
  final bool isCurrentUser;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final net = summary.netBalance;

    final netColor = net > 0.01
        ? AppColors.positive
        : (net < -0.01 ? AppColors.negative : theme.colorScheme.onSurfaceVariant);

    final statusLabel = net > 0.01
        ? (s.isArabic ? 'له فلوس' : 'Gets back')
        : (net < -0.01
            ? (s.isArabic ? 'عليه فلوس' : 'Owes')
            : (s.isArabic ? 'متصفي' : 'Settled'));

    final boxLabel = s.isArabic ? 'أودع بالصندوق' : 'Put in Box';
    final pocketLabel = s.isArabic ? 'دفع من جيبه' : 'From Pocket';
    final shareLabel = s.isArabic ? 'نصيبه من المصاريف' : 'Fair Share';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => SplitGuideSheet.show(
          context,
          currency: currency,
          memberSummary: summary,
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: summary.member.isLeader
                        ? AppColors.warning.withValues(alpha: 0.16)
                        : theme.colorScheme.primary.withValues(alpha: 0.14),
                    child: Text(
                      summary.member.initials,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: summary.member.isLeader
                            ? AppColors.warning
                            : theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              summary.member.displayName,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (summary.member.isLeader)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.warning.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  s.leader,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.warning,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.isArabic
                              ? 'اضغط لعرض تفصيل الحسبة'
                              : 'Tap for full calculation details',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        CurrencyFormatter.format(net, currency, showSign: true),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: netColor,
                        ),
                      ),
                      Text(
                        statusLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: netColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Non-truncated wrapped pills showing Box, Pocket, and Fair Share clearly
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _MetricChip(
                    label: boxLabel,
                    value: CurrencyFormatter.format(
                        summary.poolDeposited, currency),
                    accent: AppColors.warning,
                  ),
                  _MetricChip(
                    label: pocketLabel,
                    value: CurrencyFormatter.format(
                        summary.outOfPocketPaid, currency),
                    accent: AppColors.secondary,
                  ),
                  _MetricChip(
                    label: shareLabel,
                    value:
                        CurrencyFormatter.format(summary.evenShare, currency),
                    accent: theme.colorScheme.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $value',
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}
