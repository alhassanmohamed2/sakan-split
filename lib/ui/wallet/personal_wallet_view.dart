import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/personal_expense.dart';
import '../../providers/app_providers.dart';
import '../../providers/personal_wallet_provider.dart';
import '../widgets/ux_feedback_widgets.dart';
import 'add_personal_expense_sheet.dart';

class PersonalWalletView extends ConsumerStatefulWidget {
  const PersonalWalletView({
    super.key,
    required this.currentUserId,
    required this.currency,
  });

  final String currentUserId;
  final String currency;

  @override
  ConsumerState<PersonalWalletView> createState() => _PersonalWalletViewState();
}

class _PersonalWalletViewState extends ConsumerState<PersonalWalletView> {
  PersonalCategory? _selectedCategory;
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _editBudgetDialog(double currentBudget) async {
    final s = AppStrings.of(context);
    final ctrl = TextEditingController(
      text: currentBudget > 0 ? currentBudget.round().toString() : '',
    );
    final saved = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.monthlyBudget),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: s.amount,
            helperText: s.budgetHint,
            suffixText: widget.currency,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () {
              final val =
                  double.tryParse(ctrl.text.trim().replaceAll(',', '.')) ?? 0.0;
              Navigator.of(ctx).pop(val);
            },
            child: Text(s.confirm),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (saved != null) {
      HapticFeedback.mediumImpact();
      await ref.read(personalWalletProvider.notifier).setMonthlyBudget(saved);
    }
  }

  Future<void> _deleteWithUndo(PersonalExpense item) async {
    final s = AppStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(personalWalletProvider.notifier);

    HapticFeedback.lightImpact();
    await notifier.deleteExpense(item.id);

    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('${s.itemDeleted}: ${item.title}'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: s.undo,
          onPressed: () => notifier.restoreExpense(item),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final wallet = ref.watch(personalWalletProvider);
    final aptShare = ref
            .watch(splitReportProvider)
            ?.summaryFor(widget.currentUserId)
            ?.evenShare ??
        0.0;

    if (!wallet.isLoaded) {
      return const DashboardSkeleton();
    }

    final analytics =
        wallet.computeAnalytics(currentApartmentShare: aptShare);
    final monthTitle = DateFormat('MMMM yyyy').format(wallet.activeMonth);

    final q = _query.trim().toLowerCase();
    final filtered = analytics.expenses.where((e) {
      if (_selectedCategory != null && e.category != _selectedCategory) {
        return false;
      }
      if (q.isNotEmpty) {
        return e.title.toLowerCase().contains(q) ||
            e.note.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    final sortedCats = analytics.categoryTotals.entries
        .where((e) => e.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        // Distinct Royal Indigo/Violet Personal Hero Card
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [const Color(0xFF3730A3), const Color(0xFF1E1B4B)]
                  : [const Color(0xFF4F46E5), const Color(0xFF6D28D9)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4F46E5).withValues(alpha: 0.25),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Privacy Pill + Month Switcher
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.lock_rounded,
                            color: Colors.white, size: 13),
                        const SizedBox(width: 5),
                        Text(
                          s.myPrivateWallet,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => ref
                        .read(personalWalletProvider.notifier)
                        .changeMonth(-1),
                    icon: const Icon(Icons.chevron_left_rounded,
                        color: Colors.white),
                    visualDensity: VisualDensity.compact,
                  ),
                  Text(
                    monthTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  IconButton(
                    onPressed: () => ref
                        .read(personalWalletProvider.notifier)
                        .changeMonth(1),
                    icon: const Icon(Icons.chevron_right_rounded,
                        color: Colors.white),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Text(
                s.totalMonthlyOutflow,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: AnimatedCurrencyText(
                      amount: analytics.effectiveTotal,
                      currency: widget.currency,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _editBudgetDialog(wallet.monthlyBudget),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.35)),
                      minimumSize: const Size(48, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.tune_rounded, size: 16),
                    label: Text(
                      wallet.monthlyBudget > 0 ? s.editBudget : s.setBudget,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),

              if (wallet.monthlyBudget > 0) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: analytics.budgetUsageRatio.clamp(0.0, 1.0),
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      analytics.budgetUsageRatio >= 1.0
                          ? const Color(0xFFFDA4AF)
                          : (analytics.budgetUsageRatio >= 0.8
                              ? const Color(0xFFFCD34D)
                              : const Color(0xFF6EE7B7)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      analytics.remainingBudget >= 0
                          ? '${s.budgetRemaining}: ${CurrencyFormatter.format(analytics.remainingBudget, widget.currency)}'
                          : '${s.overBudgetBy}: ${CurrencyFormatter.format(analytics.remainingBudget.abs(), widget.currency)}',
                      style: TextStyle(
                        color: analytics.remainingBudget >= 0
                            ? const Color(0xFFA7F3D0)
                            : const Color(0xFFFDA4AF),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (analytics.dailyAllowanceRemaining > 0)
                      Text(
                        '${s.dailySafeSpend}: ${CurrencyFormatter.format(analytics.dailyAllowanceRemaining, widget.currency)}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ],

              const SizedBox(height: 16),

              // Private Spend vs Apartment Share Breakdown Box
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            s.privateSpentOnly,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 4),
                          AnimatedCurrencyText(
                            amount: analytics.privateSpent,
                            currency: widget.currency,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 28,
                      width: 1,
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            s.myApartmentShare,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 4),
                          AnimatedCurrencyText(
                            amount: analytics.apartmentShare,
                            currency: widget.currency,
                            style: TextStyle(
                              color: wallet.includeApartmentShare
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.45),
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Toggle combining Apartment Share into Personal Budget
        Card(
          child: SwitchListTile(
            value: wallet.includeApartmentShare,
            onChanged: (_) {
              HapticFeedback.selectionClick();
              ref
                  .read(personalWalletProvider.notifier)
                  .toggleIncludeApartmentShare();
            },
            secondary: const Icon(Icons.merge_type_rounded,
                color: Color(0xFF6366F1)),
            title: Text(
              s.includeApartmentShareLabel,
              style: theme.textTheme.bodySmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              s.privateBadge,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            dense: true,
          ),
        ),

        // Personal Category Breakdown Bar
        if (analytics.privateSpent > 0 && sortedCats.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.categoryBreakdown,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      height: 12,
                      child: Row(
                        children: [
                          for (int i = 0; i < sortedCats.length; i++)
                            Expanded(
                              flex: ((sortedCats[i].value /
                                          analytics.privateSpent) *
                                      1000)
                                  .round()
                                  .clamp(1, 1000),
                              child: Container(
                                color: sortedCats[i].key.color,
                                margin: EdgeInsetsDirectional.only(
                                  end: i < sortedCats.length - 1 ? 2 : 0,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 14,
                    runSpacing: 8,
                    children: sortedCats.take(5).map((entry) {
                      final pct =
                          ((entry.value / analytics.privateSpent) * 100)
                              .round();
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
                            '${s.personalCategoryName(entry.key)} ($pct%)',
                            style: theme.textTheme.bodySmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 14),

        // Search & Category Filter
        if (analytics.expenses.isNotEmpty) ...[
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: s.searchPersonalHint,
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
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: FilterChip(
                    selected: _selectedCategory == null,
                    label: Text(s.filterAll),
                    onSelected: (_) => setState(() => _selectedCategory = null),
                  ),
                ),
                ...PersonalCategory.values.map((cat) {
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: FilterChip(
                      selected: _selectedCategory == cat,
                      avatar: Icon(cat.icon, size: 15, color: cat.color),
                      label: Text(s.personalCategoryName(cat)),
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
          const SizedBox(height: 12),
        ],

        // Personal Expense List
        if (filtered.isEmpty)
          EmptyStateCard(
            icon: Icons.account_balance_wallet_rounded,
            title: analytics.expenses.isEmpty
                ? s.noPersonalExpensesYet
                : s.noMatchingExpenses,
            subtitle: analytics.expenses.isEmpty
                ? s.noPersonalExpensesSubtitle
                : null,
            actionLabel:
                analytics.expenses.isEmpty ? s.addPersonalExpense : null,
            onAction: analytics.expenses.isEmpty
                ? () => AddPersonalExpenseSheet.show(
                      context,
                      currency: widget.currency,
                    )
                : null,
          )
        else
          for (final item in filtered) ...[
            Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => AddPersonalExpenseSheet.show(
                  context,
                  currency: widget.currency,
                  existing: item,
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: item.category.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          item.category.icon,
                          color: item.category.color,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${s.personalCategoryName(item.category)} • ${DateFormat('d MMM, HH:mm').format(item.date)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (item.note.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                item.note,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant
                                      .withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.format(
                                item.amount, widget.currency),
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          IconButton(
                            onPressed: () => _deleteWithUndo(item),
                            icon: const Icon(Icons.delete_outline_rounded,
                                size: 18),
                            color: theme.colorScheme.onSurfaceVariant,
                            constraints: const BoxConstraints(
                                minWidth: 40, minHeight: 34),
                            padding: EdgeInsets.zero,
                            tooltip: s.delete,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}
