import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/split_engine.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';

/// Opens a crystal-clear explanation of Box (Pool), Pocket, Fair Share, and Net Balance,
/// optionally showing the exact step-by-step math for a tapped roommate!
class SplitGuideSheet extends StatelessWidget {
  const SplitGuideSheet({
    super.key,
    required this.currency,
    this.memberSummary,
  });

  final String currency;
  final MemberSplitSummary? memberSummary;

  static Future<void> show(
    BuildContext context, {
    required String currency,
    MemberSplitSummary? memberSummary,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SplitGuideSheet(
        currency: currency,
        memberSummary: memberSummary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final isAr = s.isArabic;
    final m = memberSummary;

    return DraggableScrollableSheet(
      initialChildSize: m != null ? 0.78 : 0.72,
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
              const SizedBox(height: 16),

              if (m != null) ...[
                Text(
                  isAr
                      ? 'تفصيل حساب ${m.member.displayName}'
                      : '${m.member.displayName}\'s Account Breakdown',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _MathRow(
                          label: isAr
                              ? '1. أودع في صندوق الشقة (Box)'
                              : '1. Put in Apartment Box (Pool)',
                          value: CurrencyFormatter.format(
                              m.poolDeposited, currency),
                          color: AppColors.warning,
                        ),
                        const SizedBox(height: 10),
                        _MathRow(
                          label: isAr
                              ? '+ 2. دفع للشقة من جيبه الخاص (Pocket)'
                              : '+ 2. Paid from Personal Pocket',
                          value: CurrencyFormatter.format(
                              m.outOfPocketPaid, currency),
                          color: AppColors.secondary,
                        ),
                        const Divider(height: 20),
                        _MathRow(
                          label: isAr
                              ? '= إجمالي ما دفعه فعلياً'
                              : '= Total Contributed',
                          value: CurrencyFormatter.format(
                              m.totalContributed, currency),
                          bold: true,
                        ),
                        const SizedBox(height: 10),
                        _MathRow(
                          label: isAr
                              ? '− نصيبه العادل من مصاريف الشقة (Share)'
                              : '− Fair Share of Apartment Expenses',
                          value:
                              '-${CurrencyFormatter.format(m.evenShare, currency)}',
                        ),
                        const Divider(height: 20),
                        _MathRow(
                          label: m.netBalance > 0.01
                              ? (isAr
                                  ? '= الصافي (له فلوس ترجع له)'
                                  : '= Net Result (Gets money back)')
                              : (m.netBalance < -0.01
                                  ? (isAr
                                      ? '= الصافي (عليه فلوس يدفعها)'
                                      : '= Net Result (Owes money)')
                                  : (isAr
                                      ? '= الصافي (متصفي تماماً)'
                                      : '= Net Result (All settled up)')),
                          value: CurrencyFormatter.format(
                              m.netBalance, currency,
                              showSign: true),
                          bold: true,
                          color: m.netBalance > 0.01
                              ? AppColors.positive
                              : (m.netBalance < -0.01
                                  ? AppColors.negative
                                  : null),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              Text(
                isAr
                    ? 'شرح المصطلحات وطريقة الحساب'
                    : 'What Do Box, Pocket & Share Mean?',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),

              _GlossaryCard(
                icon: Icons.savings_rounded,
                color: AppColors.warning,
                title: isAr
                    ? 'صندوق الشقة (Box / Pool)'
                    : 'Apartment Box (Shared Pool)',
                body: isAr
                    ? 'الفلوس المشتركة التي يجمعها الأعضاء في صندوق الشقة. أي مبلغ يضعه العضو في الصندوق يُحسب في رصيده، وأي مصروف يُدفع "من الصندوق" يُخصم من هذا الرصيد المشترك.'
                    : 'The shared cash box for the apartment. Money a roommate puts into the box counts toward what they contributed, and expenses paid "From Shared Pool" come out of this box.',
              ),
              const SizedBox(height: 10),
              _GlossaryCard(
                icon: Icons.person_rounded,
                color: AppColors.secondary,
                title: isAr
                    ? 'من الجيب الشخصي (Pocket)'
                    : 'Out of Pocket (Personal Money)',
                body: isAr
                    ? 'عندما يشتري عضو شيئاً للشقة من فلوسه الخاصة (وليس من الصندوق). التطبيق يحسب هذا المبلغ لصالحه تلقائياً ويعوضه عنه في التصفية.'
                    : 'When a roommate buys something for the apartment using their own wallet instead of the shared box. They get full credit for this amount.',
              ),
              const SizedBox(height: 10),
              _GlossaryCard(
                icon: Icons.pie_chart_rounded,
                color: AppColors.primary,
                title: isAr
                    ? 'نصيب الفرد (Fair Share)'
                    : 'Fair Share (Share)',
                body: isAr
                    ? 'نصيب العضو بالتساوي من إجمالي مصاريف الشقة في هذه الفترة (إجمالي المصاريف ÷ عدد الأعضاء المشاركين).'
                    : 'Each roommate\'s fair equal portion of total apartment expenses during the period (Total Spent ÷ Roommates).',
              ),
              const SizedBox(height: 10),
              _GlossaryCard(
                icon: Icons.balance_rounded,
                color: AppColors.positive,
                title: isAr
                    ? 'الصافي النهائي (+ له / − عليه)'
                    : 'Net Balance (+ Gets Back / − Owes)',
                body: isAr
                    ? 'المعادلة بكل بساطة:\n(ما وضعه بالصندوق + ما دفعه من جيبه) − نصيبه من المصاريف.\n• إذا كان موجباً (+ أخضر): دفع أكثر من نصيبه، فله فلوس ترجع له.\n• إذا كان سالباً (− أحمر): دفع أقل من نصيبه، فعليه دفع الفرق.'
                    : 'Simple formula:\n(Put in Box + Paid from Pocket) − Fair Share.\n• Positive (+ Green): Paid more than their share → gets refunded.\n• Negative (− Red): Paid less than their share → owes the difference.',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MathRow extends StatelessWidget {
  const _MathRow({
    required this.label,
    required this.value,
    this.color,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _GlossaryCard extends StatelessWidget {
  const _GlossaryCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
