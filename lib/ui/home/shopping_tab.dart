import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/apartment_group.dart';
import '../../models/billing_period.dart';
import '../../models/shopping_item.dart';
import '../../providers/app_providers.dart';
import '../sheets/add_expense_sheet.dart';
import '../widgets/ux_feedback_widgets.dart';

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
    HapticFeedback.lightImpact();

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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      children: [
        // Spacious 2-row Add Grocery Card (zero truncated hints or labels!)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nameCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: s.itemName,
                    hintText: s.itemNameHint,
                    prefixIcon:
                        const Icon(Icons.add_shopping_cart_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _qtyCtrl,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _addItem(),
                        decoration: InputDecoration(
                          labelText: s.quantityOptional,
                          prefixIcon:
                              const Icon(Icons.numbers_rounded, size: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      onPressed: _addItem,
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: Text(s.addItem),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        if (items.isEmpty)
          EmptyStateCard(
            icon: Icons.shopping_cart_outlined,
            title: s.shoppingEmpty,
          )
        else ...[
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
                onToggle: () {
                  HapticFeedback.selectionClick();
                  ref
                      .read(firestoreRepositoryProvider)
                      .toggleShoppingItemBought(
                        groupId: widget.group.id,
                        item: item,
                        actorName: widget.currentMember.displayName,
                      );
                },
                onConvert: () => _convertToExpense(item),
                onDelete: () =>
                    ref.read(firestoreRepositoryProvider).deleteShoppingItem(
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
                onToggle: () {
                  HapticFeedback.selectionClick();
                  ref
                      .read(firestoreRepositoryProvider)
                      .toggleShoppingItemBought(
                        groupId: widget.group.id,
                        item: item,
                        actorName: widget.currentMember.displayName,
                      );
                },
                onConvert: () => _convertToExpense(item),
                onDelete: () =>
                    ref.read(firestoreRepositoryProvider).deleteShoppingItem(
                          groupId: widget.group.id,
                          itemId: item.id,
                        ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ],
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
        padding: const EdgeInsets.fromLTRB(6, 10, 10, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: item.isBought,
                  onChanged: (_) => onToggle(),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          softWrap: true,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            decoration: item.isBought
                                ? TextDecoration.lineThrough
                                : null,
                            color: item.isBought
                                ? theme.colorScheme.onSurfaceVariant
                                : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (item.quantity.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  item.quantity,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                            Text(
                              '${s.paidBy}: ${item.addedByName}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.close_rounded, size: 19),
                  color: theme.colorScheme.onSurfaceVariant,
                  tooltip: s.delete,
                ),
              ],
            ),
            if (item.convertedToExpense || canConvert)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 48, top: 4),
                child: item.convertedToExpense
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.positive.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '✓ ${s.logged}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.positive,
                          ),
                        ),
                      )
                    : FilledButton.tonalIcon(
                        onPressed: onConvert,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        icon: const Icon(Icons.receipt_long_rounded, size: 16),
                        label: Text(
                          s.logAsExpense,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}
