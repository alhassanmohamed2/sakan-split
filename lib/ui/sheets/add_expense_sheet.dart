import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_error_mapper.dart';
import '../../models/apartment_group.dart';
import '../../models/billing_period.dart';
import '../../models/expense.dart';
import '../../providers/app_providers.dart';

class AddExpenseSheet extends ConsumerStatefulWidget {
  const AddExpenseSheet({
    super.key,
    required this.group,
    required this.period,
    required this.currentMember,
    this.existingExpense,
    this.initialTitle,
    this.onSaved,
  });

  final ApartmentGroup group;
  final BillingPeriod period;
  final GroupMember currentMember;
  final Expense? existingExpense;
  final String? initialTitle;
  final VoidCallback? onSaved;

  static Future<bool?> show(
    BuildContext context, {
    required ApartmentGroup group,
    required BillingPeriod period,
    required GroupMember currentMember,
    Expense? existingExpense,
    String? initialTitle,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => AddExpenseSheet(
        group: group,
        period: period,
        currentMember: currentMember,
        existingExpense: existingExpense,
        initialTitle: initialTitle,
      ),
    );
  }

  @override
  ConsumerState<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends ConsumerState<AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;

  late ExpenseCategory _category;
  late PaymentSource _source;
  late Set<String> _selectedParticipantUids;
  bool _saving = false;

  bool get _isEditing => widget.existingExpense != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingExpense;
    final allUids = widget.group.memberList.map((m) => m.uid).toSet();

    _titleCtrl = TextEditingController(
      text: existing?.title ?? widget.initialTitle ?? '',
    );
    _amountCtrl = TextEditingController(
      text: existing != null ? _formatInitialAmount(existing.amount) : '',
    );
    _noteCtrl = TextEditingController(text: existing?.note ?? '');
    _category = existing?.category ?? ExpenseCategory.groceries;
    _source = existing?.paymentSource ?? PaymentSource.pool;

    if (existing != null && existing.participantIds.isNotEmpty) {
      final filtered = existing.participantIds.where(allUids.contains).toSet();
      _selectedParticipantUids = filtered.isNotEmpty ? filtered : allUids;
    } else {
      _selectedParticipantUids = allUids;
    }
  }

  String _formatInitialAmount(double val) {
    return (val - val.roundToDouble()).abs() < 0.005
        ? val.round().toString()
        : val.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _applyPreset(String label, ExpenseCategory category) {
    HapticFeedback.selectionClick();
    setState(() {
      _titleCtrl.text = label;
      _category = category;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final amount =
        double.tryParse(_amountCtrl.text.trim().replaceAll(',', '.'));
    if (amount == null || amount <= 0 || amount > 1000000000) return;

    final allMembers = widget.group.memberList;
    final isEveryone = _selectedParticipantUids.length >= allMembers.length;
    final participantIds =
        isEveryone ? const <String>[] : _selectedParticipantUids.toList();

    setState(() => _saving = true);
    try {
      final repo = ref.read(firestoreRepositoryProvider);
      if (_isEditing) {
        await repo.updateExpense(
          groupId: widget.group.id,
          periodId: widget.period.id,
          expenseId: widget.existingExpense!.id,
          title: _titleCtrl.text,
          amount: amount,
          category: _category,
          paymentSource: _source,
          note: _noteCtrl.text,
          participantIds: participantIds,
        );
      } else {
        await repo.addExpense(
          groupId: widget.group.id,
          periodId: widget.period.id,
          currency: widget.group.currency,
          title: _titleCtrl.text,
          amount: amount,
          category: _category,
          paymentSource: _source,
          paidBy: widget.currentMember,
          note: _noteCtrl.text,
          date: DateTime.now(),
          participantIds: participantIds,
        );
      }
      HapticFeedback.mediumImpact();
      widget.onSaved?.call();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        final s = AppStrings.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppErrorMapper.toUserMessage(e, isArabic: s.isArabic)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final members = widget.group.memberList;

    final presets = <(String, ExpenseCategory)>[
      (s.presetGroceries, ExpenseCategory.groceries),
      (s.presetElectricity, ExpenseCategory.utilities),
      (s.presetWaterGas, ExpenseCategory.utilities),
      (s.presetWifi, ExpenseCategory.internet),
      (s.presetDrinkingWater, ExpenseCategory.groceries),
      (s.presetRent, ExpenseCategory.rent),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isEditing ? s.editExpense : s.addExpense,
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),

              // 1-Tap Quick Recurring Bill Presets
              if (!_isEditing && widget.initialTitle == null) ...[
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: presets.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final (label, cat) = presets[index];
                      return ActionChip(
                        avatar: Icon(cat.icon, size: 15, color: cat.color),
                        label: Text(label, style: const TextStyle(fontSize: 12)),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _applyPreset(label, cat),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Amount input (hero style)
              TextFormField(
                controller: _amountCtrl,
                autofocus: !_isEditing && widget.initialTitle == null,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                ],
                style: theme.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  labelText: s.amount,
                  suffixText: widget.group.currency,
                  suffixStyle: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
                validator: (v) {
                  final parsed =
                      double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                  if (parsed == null || parsed <= 0 || parsed > 1000000000) {
                    return s.isArabic
                        ? 'أدخل مبلغاً صحيحاً'
                        : 'Enter a valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // Title input
              TextFormField(
                controller: _titleCtrl,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: s.whatDidYouPayFor,
                  hintText: s.expenseTitleHint,
                  prefixIcon: const Icon(Icons.edit_note_rounded),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return s.isArabic
                        ? 'اكتب سبب المصروف'
                        : 'Enter what you paid for';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Payment Source Selector (Pool vs Out of Pocket)
              Text(
                s.paidFrom,
                style: theme.textTheme.labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _SourceChoiceCard(
                      selected: _source == PaymentSource.pool,
                      title: s.sharedPool,
                      subtitle: s.paidFromPoolDesc,
                      icon: Icons.account_balance_wallet_rounded,
                      accentColor: AppColors.warning,
                      onTap: () => setState(() => _source = PaymentSource.pool),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SourceChoiceCard(
                      selected: _source == PaymentSource.outOfPocket,
                      title: s.outOfPocket,
                      subtitle: s.paidOutOfPocketDesc,
                      icon: Icons.person_rounded,
                      accentColor: AppColors.secondary,
                      onTap: () =>
                          setState(() => _source = PaymentSource.outOfPocket),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Category Chips
              Text(
                s.category,
                style: theme.textTheme.labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ExpenseCategory.values.map((cat) {
                  final selected = _category == cat;
                  return ChoiceChip(
                    selected: selected,
                    onSelected: (_) => setState(() => _category = cat),
                    avatar: Icon(
                      cat.icon,
                      size: 16,
                      color: selected ? Colors.white : cat.color,
                    ),
                    selectedColor: cat.color,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : null,
                      fontWeight: FontWeight.w600,
                    ),
                    label: Text(s.categoryName(cat)),
                  );
                }).toList(),
              ),

              // Optional Participant Selector when > 1 roommate
              if (members.length > 1) ...[
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      s.splitAmong,
                      style: theme.textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (_selectedParticipantUids.length < members.length)
                      TextButton(
                        onPressed: () => setState(() {
                          _selectedParticipantUids =
                              members.map((m) => m.uid).toSet();
                        }),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: Text(s.splitEveryone),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: members.map((m) {
                    final checked = _selectedParticipantUids.contains(m.uid);
                    return FilterChip(
                      selected: checked,
                      label: Text(m.displayName),
                      onSelected: (val) {
                        if (!val && _selectedParticipantUids.length <= 1) {
                          return; // At least 1 participant must share the expense
                        }
                        HapticFeedback.selectionClick();
                        setState(() {
                          if (val) {
                            _selectedParticipantUids.add(m.uid);
                          } else {
                            _selectedParticipantUids.remove(m.uid);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],

              const SizedBox(height: 14),

              // Optional Note
              TextFormField(
                controller: _noteCtrl,
                decoration: InputDecoration(
                  labelText: s.noteOptional,
                  prefixIcon: const Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 20),

              FilledButton.icon(
                onPressed: _saving ? null : _submit,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(_isEditing ? s.updateExpenseBtn : s.saveExpense),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceChoiceCard extends StatelessWidget {
  const _SourceChoiceCard({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: selected
              ? accentColor.withValues(alpha: 0.14)
              : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
          border: Border.all(
            color: selected ? accentColor : Colors.transparent,
            width: 1.6,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon,
                color: selected
                    ? accentColor
                    : theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 6),
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected ? accentColor : null,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
