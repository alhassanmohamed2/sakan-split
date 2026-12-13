import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/apartment_group.dart';
import '../../models/billing_period.dart';
import '../../models/expense.dart';
import '../../providers/app_providers.dart';
import '../widgets/expense_tile.dart';

class ExpensesTab extends ConsumerStatefulWidget {
  const ExpensesTab({
    super.key,
    required this.group,
    required this.period,
    required this.currentUserId,
  });

  final ApartmentGroup group;
  final BillingPeriod period;
  final String currentUserId;

  @override
  ConsumerState<ExpensesTab> createState() => _ExpensesTabState();
}

class _ExpensesTabState extends ConsumerState<ExpensesTab> {
  bool _showDeposits = false;
  ExpenseCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final expenses = ref.watch(expensesProvider).value ?? const [];
    final deposits = ref.watch(depositsProvider).value ?? const [];
    final isLeader = widget.group.isLeader(widget.currentUserId);
    final canEdit = widget.period.isActive;

    final filteredExpenses = _selectedCategory == null
        ? expenses
        : expenses.where((e) => e.category == _selectedCategory).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: false,
                icon: const Icon(Icons.receipt_long_rounded),
                label: Text('${s.tabExpenses} (${expenses.length})'),
              ),
              ButtonSegment(
                value: true,
                icon: const Icon(Icons.savings_rounded),
                label: Text('${s.poolDeposits} (${deposits.length})'),
              ),
            ],
            selected: {_showDeposits},
            onSelectionChanged: (val) =>
                setState(() => _showDeposits = val.first),
          ),
        ),
        if (!_showDeposits) ...[
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    selected: _selectedCategory == null,
                    label: Text(s.filterAll),
                    onSelected: (_) => setState(() => _selectedCategory = null),
                  ),
                ),
                ...ExpenseCategory.values.map((cat) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      selected: _selectedCategory == cat,
                      avatar: Icon(cat.icon, size: 15, color: cat.color),
                      label: Text(s.categoryName(cat)),
                      onSelected: (_) => setState(() {
                        _selectedCategory =
                            _selectedCategory == cat ? null : cat;
                      }),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filteredExpenses.isEmpty
                ? Center(
                    child: Text(
                      s.noExpensesYet,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                    itemCount: filteredExpenses.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final exp = filteredExpenses[index];
                      final canDelete = canEdit &&
                          (isLeader || exp.paidById == widget.currentUserId);
                      return ExpenseTile(
                        expense: exp,
                        currency: widget.group.currency,
                        canDelete: canDelete,
                        onDelete: () => ref
                            .read(firestoreRepositoryProvider)
                            .deleteExpense(
                              groupId: widget.group.id,
                              periodId: widget.period.id,
                              expenseId: exp.id,
                            ),
                      );
                    },
                  ),
          ),
        ] else ...[
          Expanded(
            child: deposits.isEmpty
                ? Center(
                    child: Text(
                      s.noDepositsYet,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                    itemCount: deposits.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final d = deposits[index];
                      return Card(
                        child: ListTile(
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.positive.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.savings_rounded,
                              color: AppColors.positive,
                            ),
                          ),
                          title: Text(
                            d.contributorName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            d.note.isNotEmpty
                                ? '${d.note} • ${DateFormat('d MMM').format(d.createdAt)}'
                                : DateFormat('d MMM, HH:mm')
                                    .format(d.createdAt),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                CurrencyFormatter.format(
                                    d.amount, widget.group.currency,
                                    showSign: true),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.positive,
                                  fontSize: 15,
                                ),
                              ),
                              if (canEdit && isLeader)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded,
                                      size: 18),
                                  onPressed: () => ref
                                      .read(firestoreRepositoryProvider)
                                      .deleteDeposit(
                                        groupId: widget.group.id,
                                        periodId: widget.period.id,
                                        depositId: d.id,
                                      ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ],
    );
  }
}
