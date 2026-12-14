import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/apartment_group.dart';
import '../../models/billing_period.dart';
import '../../models/expense.dart';
import '../../models/pool_deposit.dart';
import '../../providers/app_providers.dart';
import '../sheets/add_deposit_sheet.dart';
import '../sheets/add_expense_sheet.dart';
import '../sheets/expense_detail_sheet.dart';
import '../widgets/expense_tile.dart';
import '../widgets/ux_feedback_widgets.dart';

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
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _deleteExpenseWithUndo(Expense exp) async {
    final s = AppStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(firestoreRepositoryProvider);

    HapticFeedback.lightImpact();
    await repo.deleteExpense(
      groupId: widget.group.id,
      periodId: widget.period.id,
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
          onPressed: () {
            repo.restoreExpense(
              groupId: widget.group.id,
              periodId: widget.period.id,
              expense: exp,
            );
          },
        ),
      ),
    );
  }

  Future<void> _deleteDepositWithUndo(PoolDeposit deposit) async {
    final s = AppStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(firestoreRepositoryProvider);

    HapticFeedback.lightImpact();
    await repo.deleteDeposit(
      groupId: widget.group.id,
      periodId: widget.period.id,
      depositId: deposit.id,
    );

    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('${s.itemDeleted}: ${deposit.contributorName}'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: s.undo,
          onPressed: () {
            repo.restoreDeposit(
              groupId: widget.group.id,
              periodId: widget.period.id,
              deposit: deposit,
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final expenses = ref.watch(expensesProvider).value ?? const [];
    final deposits = ref.watch(depositsProvider).value ?? const [];
    final isLeader = widget.group.isLeader(widget.currentUserId);
    final canEdit = widget.period.isActive;
    final memberCount = widget.group.memberList.length;

    final currentMember = widget.group.members[widget.currentUserId] ??
        GroupMember(
          uid: widget.currentUserId,
          displayName: 'Member',
          email: '',
          role: isLeader ? 'leader' : 'member',
          joinedAt: DateTime.now(),
        );

    final normalizedQuery = _query.trim().toLowerCase();
    final filteredExpenses = expenses.where((e) {
      if (_selectedCategory != null && e.category != _selectedCategory) {
        return false;
      }
      if (normalizedQuery.isNotEmpty) {
        final matchTitle = e.title.toLowerCase().contains(normalizedQuery);
        final matchPayer = e.paidByName.toLowerCase().contains(normalizedQuery);
        final matchNote = e.note.toLowerCase().contains(normalizedQuery);
        if (!matchTitle && !matchPayer && !matchNote) return false;
      }
      return true;
    }).toList();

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
          if (expenses.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: s.searchExpensesHint,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  isDense: true,
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                ),
              ),
            ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: FilterChip(
                    selected: _selectedCategory == null,
                    label: Text(s.filterAll),
                    onSelected: (_) => setState(() => _selectedCategory = null),
                  ),
                ),
                ...ExpenseCategory.values.map((cat) {
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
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
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: EmptyStateCard(
                        icon: Icons.receipt_long_rounded,
                        title: expenses.isEmpty
                            ? s.noExpensesYet
                            : s.noMatchingExpenses,
                        subtitle:
                            expenses.isEmpty ? s.noExpensesSubtitle : null,
                        actionLabel: (expenses.isEmpty && canEdit)
                            ? s.addExpense
                            : null,
                        onAction: (expenses.isEmpty && canEdit)
                            ? () => AddExpenseSheet.show(
                                  context,
                                  group: widget.group,
                                  period: widget.period,
                                  currentMember: currentMember,
                                )
                            : null,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 124),
                    itemCount: filteredExpenses.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final exp = filteredExpenses[index];
                      final canModify = canEdit &&
                          (isLeader || exp.paidById == widget.currentUserId);
                      return ExpenseTile(
                        expense: exp,
                        currency: widget.group.currency,
                        totalMemberCount: memberCount,
                        canDelete: canModify,
                        onTap: () => ExpenseDetailSheet.show(
                          context,
                          expense: exp,
                          group: widget.group,
                          period: widget.period,
                          currentMember: currentMember,
                          canModify: canModify,
                          onDelete: canModify
                              ? () => _deleteExpenseWithUndo(exp)
                              : null,
                        ),
                        onDelete: () => _deleteExpenseWithUndo(exp),
                      );
                    },
                  ),
          ),
        ] else ...[
          Expanded(
            child: deposits.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: EmptyStateCard(
                        icon: Icons.savings_rounded,
                        title: s.noDepositsYet,
                        actionLabel:
                            (isLeader && canEdit) ? s.addMoney : null,
                        onAction: (isLeader && canEdit)
                            ? () => AddDepositSheet.show(
                                  context,
                                  group: widget.group,
                                  period: widget.period,
                                  leaderId: widget.currentUserId,
                                )
                            : null,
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
                                  onPressed: () => _deleteDepositWithUndo(d),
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
