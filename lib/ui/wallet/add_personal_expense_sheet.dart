import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../models/personal_expense.dart';
import '../../providers/personal_wallet_provider.dart';

class AddPersonalExpenseSheet extends ConsumerStatefulWidget {
  const AddPersonalExpenseSheet({
    super.key,
    required this.currency,
    this.existing,
  });

  final String currency;
  final PersonalExpense? existing;

  static Future<bool?> show(
    BuildContext context, {
    required String currency,
    PersonalExpense? existing,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => AddPersonalExpenseSheet(
        currency: currency,
        existing: existing,
      ),
    );
  }

  @override
  ConsumerState<AddPersonalExpenseSheet> createState() =>
      _AddPersonalExpenseSheetState();
}

class _AddPersonalExpenseSheetState
    extends ConsumerState<AddPersonalExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;

  late PersonalCategory _category;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _amountCtrl = TextEditingController(
      text: e != null
          ? ((e.amount - e.amount.roundToDouble()).abs() < 0.005
              ? e.amount.round().toString()
              : e.amount.toStringAsFixed(2))
          : '',
    );
    _noteCtrl = TextEditingController(text: e?.note ?? '');
    _category = e?.category ?? PersonalCategory.foodAndCoffee;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _applyPreset(String label, PersonalCategory category) {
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

    setState(() => _saving = true);
    final notifier = ref.read(personalWalletProvider.notifier);
    if (_isEditing) {
      await notifier.updateExpense(
        widget.existing!.copyWith(
          title: _titleCtrl.text.trim(),
          amount: amount,
          category: _category,
          note: _noteCtrl.text.trim(),
        ),
      );
    } else {
      await notifier.addExpense(
        title: _titleCtrl.text,
        amount: amount,
        category: _category,
        note: _noteCtrl.text,
        date: DateTime.now(),
        currency: widget.currency,
      );
    }
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final presets = <(String, PersonalCategory)>[
      (s.pPresetCoffee, PersonalCategory.foodAndCoffee),
      (s.pPresetTransport, PersonalCategory.transport),
      (s.pPresetMeal, PersonalCategory.foodAndCoffee),
      (s.pPresetMobile, PersonalCategory.subscriptions),
      (s.pPresetGym, PersonalCategory.healthAndGym),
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
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.lock_rounded,
                      size: 18, color: Color(0xFF6366F1)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _isEditing
                          ? s.editPersonalExpense
                          : s.addPersonalExpense,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                s.privateBadge,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF6366F1),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),

              if (!_isEditing) ...[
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
                        label:
                            Text(label, style: const TextStyle(fontSize: 12)),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _applyPreset(label, cat),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
              ],

              TextFormField(
                controller: _amountCtrl,
                autofocus: !_isEditing,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                ],
                style: theme.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  labelText: s.amount,
                  suffixText: widget.currency,
                  suffixStyle: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF6366F1),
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

              TextFormField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: s.whatDidYouPayFor,
                  prefixIcon: const Icon(Icons.edit_note_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? (s.isArabic
                        ? 'اكتب وصف المصروف'
                        : 'Enter what you paid for')
                    : null,
              ),
              const SizedBox(height: 16),

              Text(
                s.category,
                style: theme.textTheme.labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PersonalCategory.values.map((cat) {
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
                    label: Text(s.personalCategoryName(cat)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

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
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.check_rounded),
                label: Text(_isEditing ? s.updateExpenseBtn : s.saveExpense),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
