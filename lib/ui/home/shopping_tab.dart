import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/apartment_group.dart';
import '../../models/billing_period.dart';
import '../../models/shopping_item.dart';
import '../../providers/app_providers.dart';
import '../sheets/add_expense_sheet.dart';

class ShoppingTab extends ConsumerStatefulWidget {
  const ShoppingTab({
    super.key,
    required this.group,
    required this.period,
    required this.currentMember,
  });

  final ApartmentGroup group;
  final BillingPeriod period;
  final GroupMember currentMember;

  @override
  ConsumerState<ShoppingTab> createState() => _ShoppingTabState();
}

class _ShoppingTabState extends ConsumerState<ShoppingTab> {
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    super.dispose();
  }

  Future<void> _addItem() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final qty = _qtyCtrl.text.trim();
    _nameCtrl.clear();
    _qtyCtrl.clear();

    await ref.read(firestoreRepositoryProvider).addShoppingItem(
          groupId: widget.group.id,
          name: name,
          quantity: qty,
          addedBy: widget.currentMember,
        );
  }

  Future<void> _convertToExpense(ShoppingItem item) async {
    final saved = await AddExpenseSheet.show(
      context,
      group: widget.group,
      period: widget.period,
      currentMember: widget.currentMember,
      initialTitle: item.quantity.isNotEmpty
          ? '${item.name} (${item.quantity})'
          : item.name,
    );
    if (saved == true) {
      await ref.read(firestoreRepositoryProvider).markShoppingItemConverted(
            groupId: widget.group.id,
            itemId: item.id,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final items = ref.watch(shoppingListProvider).value ?? const [];

    final pending = items.where((i) => !i.isBought).toList();
    final bought = items.where((i) => i.isBought).toList();

    return Column(
      children: [
        // Quick add bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _nameCtrl,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        hintText: s.itemNameHint,
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 1,
                    child: TextField(
                      controller: _qtyCtrl,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _addItem(),
                      decoration: InputDecoration(
                        hintText: s.isArabic ? 'الكمية' : 'Qty',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _addItem,
                    icon: const Icon(Icons.add_rounded),
                    tooltip: s.addItem,
                  ),
                ],
              ),
            ),
          ),
        ),

        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shopping_cart_outlined,
                            size: 48, color: theme.colorScheme.outline),
                        const SizedBox(height: 12),
                        Text(
                          s.shoppingEmpty,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  children: [
                    if (pending.isNotEmpty) ...[
                      Text(
                        '${s.toBuy} (${pending.length})',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      for (final item in pending) ...[
                        _ShoppingRow(
                          item: item,
                          canConvert: widget.period.isActive,
                          onToggle: () => ref
                              .read(firestoreRepositoryProvider)
                              .toggleShoppingItemBought(
                                groupId: widget.group.id,
                                item: item,
                                actorName: widget.currentMember.displayName,
                              ),
                          onConvert: () => _convertToExpense(item),
                          onDelete: () => ref
                              .read(firestoreRepositoryProvider)
                              .deleteShoppingItem(
                                groupId: widget.group.id,
                                itemId: item.id,
                              ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                    if (bought.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        '${s.bought} (${bought.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final item in bought) ...[
                        _ShoppingRow(
                          item: item,
                          canConvert: widget.period.isActive,
                          onToggle: () => ref
                              .read(firestoreRepositoryProvider)
                              .toggleShoppingItemBought(
                                groupId: widget.group.id,
                                item: item,
                                actorName: widget.currentMember.displayName,
                              ),
                          onConvert: () => _convertToExpense(item),
                          onDelete: () => ref
                              .read(firestoreRepositoryProvider)
                              .deleteShoppingItem(
                                groupId: widget.group.id,
                                itemId: item.id,
                              ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _ShoppingRow extends StatelessWidget {
  const _ShoppingRow({
    required this.item,
    required this.canConvert,
    required this.onToggle,
    required this.onConvert,
    required this.onDelete,
  });

  final ShoppingItem item;
  final bool canConvert;
  final VoidCallback onToggle;
  final VoidCallback onConvert;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            Checkbox(
              value: item.isBought,
              onChanged: (_) => onToggle(),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.quantity.isNotEmpty
                        ? '${item.name} • ${item.quantity}'
                        : item.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      decoration:
                          item.isBought ? TextDecoration.lineThrough : null,
                      color: item.isBought
                          ? theme.colorScheme.onSurfaceVariant
                          : null,
                    ),
                  ),
                  Text(
                    item.addedByName,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (item.convertedToExpense)
              Chip(
                label: Text(s.logged,
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.positive)),
                backgroundColor: AppColors.positive.withValues(alpha: 0.12),
                side: BorderSide.none,
                visualDensity: VisualDensity.compact,
              )
            else if (canConvert)
              TextButton.icon(
                onPressed: onConvert,
                icon: const Icon(Icons.receipt_long_rounded, size: 16),
                label: Text(s.logAsExpense, style: const TextStyle(fontSize: 12)),
              ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.close_rounded, size: 18),
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
