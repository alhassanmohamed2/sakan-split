import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/apartment_group.dart';
import '../../models/billing_period.dart';
import '../../models/expense.dart';
import 'add_expense_sheet.dart';

class ExpenseDetailSheet extends StatelessWidget {
  const ExpenseDetailSheet({
    super.key,
    required this.expense,
    required this.group,
    required this.period,
    required this.currentMember,
    required this.canModify,
    this.onDelete,
  });

  final Expense expense;
  final ApartmentGroup group;
  final BillingPeriod period;
  final GroupMember currentMember;
  final bool canModify;
  final VoidCallback? onDelete;

  static Future<void> show(
    BuildContext context, {
    required Expense expense,
    required ApartmentGroup group,
    required BillingPeriod period,
    required GroupMember currentMember,
    required bool canModify,
    VoidCallback? onDelete,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => ExpenseDetailSheet(
        expense: expense,
        group: group,
        period: period,
        currentMember: currentMember,
        canModify: canModify,
        onDelete: onDelete,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final currency = group.currency;
    final members = group.memberList;
    final memberMap = {for (final m in members) m.uid: m};

    final validParticipantUids =
        expense.participantIds.where(memberMap.containsKey).toList();
    final participants = validParticipantUids.isNotEmpty
        ? validParticipantUids.map((id) => memberMap[id]!).toList()
        : members;
    final sharePerPerson =
        participants.isNotEmpty ? expense.amount / participants.length : 0.0;

    final fullDate =
        DateFormat('EEEE, d MMMM yyyy • hh:mm a').format(expense.date);

    final paymentMethodExplain = expense.isFromPool
        ? (s.isArabic
            ? 'دُفع من فلوس صندوق الشقة المشترك (يُخصم من رصيد الصندوق).'
            : 'Paid using money from the shared Apartment Box (deducted from box cash).')
        : (s.isArabic
            ? 'دُفع من الجيب الشخصي لـ ${expense.paidByName} (يُضاف له كرصيد دائن في حسابه).'
            : 'Paid from ${expense.paidByName}\'s own pocket (credited toward their balance).');

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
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
              const SizedBox(height: 18),

              // Header: Category Icon + Full Title + Full Amount
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: expense.category.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      expense.category.icon,
                      color: expense.category.color,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color:
                                expense.category.color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            s.categoryName(expense.category),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: expense.category.color,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          expense.title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Big Amount Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.amount,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      CurrencyFormatter.format(expense.amount, currency),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Metadata Details Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _DetailRow(
                        icon: Icons.person_rounded,
                        label: s.paidBy,
                        value: expense.paidByName,
                      ),
                      const Divider(height: 22),
                      _DetailRow(
                        icon: expense.isFromPool
                            ? Icons.account_balance_wallet_rounded
                            : Icons.payments_rounded,
                        label: s.paidFrom,
                        value:
                            expense.isFromPool ? s.sharedPool : s.outOfPocket,
                        valueColor: expense.isFromPool
                            ? AppColors.warning
                            : AppColors.secondary,
                        subtitle: paymentMethodExplain,
                      ),
                      const Divider(height: 22),
                      _DetailRow(
                        icon: Icons.schedule_rounded,
                        label: s.isArabic ? 'التاريخ والوقت' : 'Date & Time',
                        value: fullDate,
                      ),
                      if (expense.note.trim().isNotEmpty) ...[
                        const Divider(height: 22),
                        _DetailRow(
                          icon: Icons.notes_rounded,
                          label: s.isArabic ? 'ملاحظات' : 'Notes',
                          value: expense.note,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Exact Per-Roommate Split Breakdown for this Expense
              Text(
                s.isArabic
                    ? 'تفصيل تقسيم هذا المصروف (${participants.length} أعضاء)'
                    : 'Split Breakdown (${participants.length} roommates)',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Column(
                    children: [
                      for (int i = 0; i < participants.length; i++) ...[
                        if (i > 0) const Divider(height: 14),
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 15,
                              backgroundColor: theme.colorScheme.primary
                                  .withValues(alpha: 0.14),
                              child: Text(
                                participants[i].initials,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                participants[i].displayName,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              CurrencyFormatter.format(
                                  sharePerPerson, currency),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              if (canModify) ...[
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          AddExpenseSheet.show(
                            context,
                            group: group,
                            period: period,
                            currentMember: currentMember,
                            existingExpense: expense,
                          );
                        },
                        icon: const Icon(Icons.edit_rounded, size: 18),
                        label: Text(s.editExpense),
                      ),
                    ),
                    if (onDelete != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop();
                            onDelete!();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.negative,
                            side: BorderSide(
                                color:
                                    AppColors.negative.withValues(alpha: 0.5)),
                          ),
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 18),
                          label: Text(s.delete),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
