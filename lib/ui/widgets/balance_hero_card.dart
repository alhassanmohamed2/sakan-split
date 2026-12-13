import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/split_engine.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/billing_period.dart';

class BalanceHeroCard extends StatelessWidget {
  const BalanceHeroCard({
    super.key,
    required this.period,
    required this.report,
    required this.currency,
    required this.currentUserId,
  });

  final BillingPeriod period;
  final PeriodSplitReport report;
  final String currency;
  final String currentUserId;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mySummary = report.summaryFor(currentUserId);
    final myNet = mySummary?.netBalance ?? 0.0;
    final dateFmt = DateFormat('d MMM');

    final daysLeft = period.daysRemaining;
    final periodStatusLabel = period.isClosed
        ? s.closed
        : (daysLeft >= 0 ? '$daysLeft ${s.daysLeft}' : s.periodEnded);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF0F766E), const Color(0xFF1E293B)]
              : [const Color(0xFF0D9488), const Color(0xFF0F766E)],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Period title + status badge
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      period.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${dateFmt.format(period.startDate)} – ${dateFmt.format(period.endDate)}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  periodStatusLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: period.isClosed ? 1.0 : period.progress,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 18),

          // Main figure: Remaining Shared Pool Cash
          Text(
            s.remainingPool,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            CurrencyFormatter.format(report.remainingPoolCash, currency),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),

          const SizedBox(height: 16),

          // 3 Mini KPIs
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _MiniMetric(
                    label: s.poolDeposits,
                    value: CurrencyFormatter.format(
                        report.totalPoolDeposited, currency),
                  ),
                ),
                _VerticalDivider(),
                Expanded(
                  child: _MiniMetric(
                    label: s.totalSpent,
                    value: CurrencyFormatter.format(
                        report.totalExpenses, currency),
                  ),
                ),
                _VerticalDivider(),
                Expanded(
                  child: _MiniMetric(
                    label: s.evenShare,
                    value:
                        CurrencyFormatter.format(report.evenShare, currency),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Personal Net Balance Pill
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      myNet > 0.01
                          ? Icons.arrow_downward_rounded
                          : (myNet < -0.01
                              ? Icons.arrow_upward_rounded
                              : Icons.check_circle_rounded),
                      color: myNet > 0.01
                          ? const Color(0xFF6EE7B7)
                          : (myNet < -0.01
                              ? const Color(0xFFFDA4AF)
                              : Colors.white),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      myNet > 0.01
                          ? s.youAreOwed
                          : (myNet < -0.01 ? s.youOwe : s.allSettled),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                Text(
                  CurrencyFormatter.format(myNet.abs(), currency),
                  style: TextStyle(
                    color: myNet > 0.01
                        ? const Color(0xFF6EE7B7)
                        : (myNet < -0.01
                            ? const Color(0xFFFDA4AF)
                            : Colors.white),
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.75),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: Colors.white.withValues(alpha: 0.18),
    );
  }
}
