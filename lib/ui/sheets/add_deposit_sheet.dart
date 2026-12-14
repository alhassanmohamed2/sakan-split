import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/utils/app_error_mapper.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/apartment_group.dart';
import '../../models/billing_period.dart';
import '../../providers/app_providers.dart';

class AddDepositSheet extends ConsumerStatefulWidget {
  const AddDepositSheet({
    super.key,
    required this.group,
    required this.period,
    required this.leaderId,
  });

  final ApartmentGroup group;
  final BillingPeriod period;
  final String leaderId;

  static Future<bool?> show(
    BuildContext context, {
    required ApartmentGroup group,
    required BillingPeriod period,
    required String leaderId,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => AddDepositSheet(
        group: group,
        period: period,
        leaderId: leaderId,
      ),
    );
  }

  @override
  ConsumerState<AddDepositSheet> createState() => _AddDepositSheetState();
}

class _AddDepositSheetState extends ConsumerState<AddDepositSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  // Default = FALSE (Single member puts the exact typed amount into the box!).
  bool _splitTotalEqually = false;
  late GroupMember _selectedMember;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final members = widget.group.memberList;
    _selectedMember = members.firstWhere(
      (m) => m.uid == widget.leaderId,
      orElse: () => members.first,
    );
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final totalEntered =
        double.tryParse(_amountCtrl.text.trim().replaceAll(',', '.'));
    if (totalEntered == null || totalEntered <= 0 || totalEntered > 1000000000) {
      return;
    }

    setState(() => _saving = true);
    try {
      final repo = ref.read(firestoreRepositoryProvider);
      final leaderName =
          widget.group.members[widget.leaderId]?.displayName ?? 'Leader';
      final members = widget.group.memberList;

      if (_splitTotalEqually && members.isNotEmpty) {
        // Splits the EXACT typed total evenly across members (never multiplies by N!).
        final perMember =
            ((totalEntered / members.length) * 100).roundToDouble() / 100;
        await repo.addEqualPoolDepositForAll(
          groupId: widget.group.id,
          periodId: widget.period.id,
          currency: widget.group.currency,
          amountPerMember: perMember,
          members: members,
          addedById: widget.leaderId,
          addedByName: leaderName,
          note: _noteCtrl.text,
        );
      } else {
        // Exact typed amount is added for the selected member.
        await repo.addPoolDeposit(
          groupId: widget.group.id,
          periodId: widget.period.id,
          currency: widget.group.currency,
          amount: totalEntered,
          contributor: _selectedMember,
          addedById: widget.leaderId,
          addedByName: leaderName,
          note: _noteCtrl.text,
        );
      }
      HapticFeedback.mediumImpact();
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
    final typedAmount =
        double.tryParse(_amountCtrl.text.trim().replaceAll(',', '.')) ?? 0.0;
    final perMemberPreview =
        members.isNotEmpty ? typedAmount / members.length : typedAmount;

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
                s.addPoolMoneyTitle,
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                s.isArabic
                    ? 'المبلغ الذي تكتبه هو المبلغ الفعلي المضاف لصندوق الشقة. ومجموع إيداعات كل عضو يساوي إجمالي الصندوق.'
                    : 'The exact amount you enter is added to the Apartment Box. All deposits sum up to the total box balance.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),

              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: false,
                    icon: const Icon(Icons.person_rounded),
                    label: Text(s.depositModeSingle),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: const Icon(Icons.groups_rounded),
                    label: Text(
                      s.isArabic ? 'تقسيم المبلغ بالتساوي' : 'Split Total Equally',
                    ),
                  ),
                ],
                selected: {_splitTotalEqually},
                onSelectionChanged: (val) =>
                    setState(() => _splitTotalEqually = val.first),
              ),
              const SizedBox(height: 16),

              if (!_splitTotalEqually) ...[
                DropdownButtonFormField<String>(
                  initialValue: _selectedMember.uid,
                  decoration: InputDecoration(
                    labelText: s.isArabic
                        ? 'من وضع هذا المبلغ في الصندوق؟'
                        : 'Who added this money to the box?',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                  ),
                  items: members
                      .map((m) => DropdownMenuItem(
                            value: m.uid,
                            child: Text(m.displayName),
                          ))
                      .toList(),
                  onChanged: (uid) {
                    if (uid == null) return;
                    final found = members.firstWhere((m) => m.uid == uid);
                    setState(() => _selectedMember = found);
                  },
                ),
                const SizedBox(height: 12),
              ],

              TextFormField(
                controller: _amountCtrl,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                ],
                style: theme.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  labelText: s.isArabic
                      ? 'المبلغ المضاف للصندوق'
                      : 'Total Amount Added to Box',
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

              if (typedAmount > 0) ...[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              s.totalAdded,
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            CurrencyFormatter.format(
                              typedAmount,
                              widget.group.currency,
                              showSign: true,
                            ),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      if (_splitTotalEqually && members.length > 1) ...[
                        const SizedBox(height: 4),
                        Text(
                          s.isArabic
                              ? 'يُسجل ${CurrencyFormatter.format(perMemberPreview, widget.group.currency)} باسم كل عضو من الأعضاء الـ ${members.length}'
                              : 'Recorded as ${CurrencyFormatter.format(perMemberPreview, widget.group.currency)} for each of the ${members.length} roommates',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),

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
                    : const Icon(Icons.savings_rounded),
                label: Text(s.saveDeposit),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
