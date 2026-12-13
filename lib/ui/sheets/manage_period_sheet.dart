import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_strings.dart';
import '../../models/apartment_group.dart';
import '../../models/billing_period.dart';
import '../../providers/app_providers.dart';

class ManagePeriodSheet extends ConsumerStatefulWidget {
  const ManagePeriodSheet({
    super.key,
    required this.group,
    required this.currentPeriod,
    this.isNewPeriod = false,
  });

  final ApartmentGroup group;
  final BillingPeriod? currentPeriod;
  final bool isNewPeriod;

  static Future<bool?> show(
    BuildContext context, {
    required ApartmentGroup group,
    required BillingPeriod? currentPeriod,
    bool isNewPeriod = false,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => ManagePeriodSheet(
        group: group,
        currentPeriod: currentPeriod,
        isNewPeriod: isNewPeriod,
      ),
    );
  }

  @override
  ConsumerState<ManagePeriodSheet> createState() => _ManagePeriodSheetState();
}

class _ManagePeriodSheetState extends ConsumerState<ManagePeriodSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late DateTime _startDate;
  late DateTime _endDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    if (widget.isNewPeriod || widget.currentPeriod == null) {
      _startDate = DateTime(now.year, now.month, now.day);
      _endDate = DateTime(now.year, now.month + 1, now.day);
      _titleCtrl = TextEditingController(
        text: DateFormat('MMMM yyyy').format(_startDate),
      );
    } else {
      _startDate = widget.currentPeriod!.startDate;
      _endDate = widget.currentPeriod!.endDate;
      _titleCtrl = TextEditingController(text: widget.currentPeriod!.title);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate.add(const Duration(days: 30));
        }
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final repo = ref.read(firestoreRepositoryProvider);
      if (widget.isNewPeriod || widget.currentPeriod == null) {
        final report = ref.read(splitReportProvider);
        await repo.startNewPeriod(
          groupId: widget.group.id,
          title: _titleCtrl.text,
          startDate: _startDate,
          endDate: _endDate,
          previousPeriodId: widget.currentPeriod?.isActive == true
              ? widget.currentPeriod!.id
              : null,
          previousTransfers: report?.transfers ?? const [],
        );
        ref.read(selectedPeriodIdProvider.notifier).select(null);
      } else {
        await repo.updatePeriodDates(
          groupId: widget.group.id,
          periodId: widget.currentPeriod!.id,
          title: _titleCtrl.text,
          startDate: _startDate,
          endDate: _endDate,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final dateFmt = DateFormat('d MMM yyyy');
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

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
                widget.isNewPeriod ? s.startNewPeriod : s.periodSettings,
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: s.periodTitle,
                  prefixIcon: const Icon(Icons.calendar_month_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? (s.isArabic ? 'أدخل اسم الفترة' : 'Enter a period name')
                    : null,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(isStart: true),
                      icon: const Icon(Icons.event_rounded, size: 18),
                      label: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(s.startDate,
                              style: theme.textTheme.labelSmall),
                          Text(dateFmt.format(_startDate),
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(isStart: false),
                      icon: const Icon(Icons.event_available_rounded, size: 18),
                      label: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(s.endDate, style: theme.textTheme.labelSmall),
                          Text(dateFmt.format(_endDate),
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(s.savePeriod),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
