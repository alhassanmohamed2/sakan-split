import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/split_engine.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';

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

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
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
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          summary.member.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (summary.member.isLeader) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.16),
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
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${s.poolDepositShort}: ${CurrencyFormatter.format(summary.poolDeposited, currency)}  •  ${s.pocketShort}: ${CurrencyFormatter.format(summary.outOfPocketPaid, currency)}',
                    style: theme.textTheme.bodySmall?.copyWith(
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
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: netColor,
                  ),
                ),
                Text(
                  '${s.share}: ${CurrencyFormatter.format(summary.evenShare, currency)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
