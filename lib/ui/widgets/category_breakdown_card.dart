import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/expense.dart';

class CategoryBreakdownCard extends StatelessWidget {
  const CategoryBreakdownCard({
    super.key,
    required this.categoryTotals,
    required this.totalExpenses,
    required this.currency,
  });

  final Map<ExpenseCategory, double> categoryTotals;
  final double totalExpenses;
  final String currency;

  @override
  Widget build(BuildContext context) {
    if (totalExpenses <= 0 || categoryTotals.isEmpty) {
      return const SizedBox.shrink();
    }

    final s = AppStrings.of(context);
    final theme = Theme.of(context);

    final sorted = categoryTotals.entries
        .where((e) => e.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.categoryBreakdown,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),

            // Proportional Segmented Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 12,
                child: Row(
                  children: [
                    for (int i = 0; i < sorted.length; i++) ...[
                      Expanded(
                        flex: ((sorted[i].value / totalExpenses) * 1000)
                            .round()
                            .clamp(1, 1000),
                        child: Container(
                          color: sorted[i].key.color,
                          margin: EdgeInsetsDirectional.only(
                            end: i < sorted.length - 1 ? 2 : 0,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Top Categories Legend
            Wrap(
              spacing: 14,
              runSpacing: 10,
              children: sorted.take(5).map((entry) {
                final pct = ((entry.value / totalExpenses) * 100).round();
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: entry.key.color,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${s.categoryName(entry.key)} ($pct%)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      CurrencyFormatter.format(entry.value, currency),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
