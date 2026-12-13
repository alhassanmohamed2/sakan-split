import 'package:intl/intl.dart';

import '../../models/apartment_group.dart';
import '../../models/billing_period.dart';
import '../services/split_engine.dart';
import 'currency_formatter.dart';

class SettlementShareFormatter {
  const SettlementShareFormatter._();

  static String formatReport({
    required ApartmentGroup group,
    required BillingPeriod period,
    required PeriodSplitReport report,
    required bool isArabic,
  }) {
    final c = group.currency;
    final dateFmt = DateFormat('d MMM yyyy');
    final buf = StringBuffer();

    if (isArabic) {
      buf.writeln('🏠 *ملخص مصاريف ${group.name}*');
      buf.writeln(
          '📅 الفترة: ${period.title} (${dateFmt.format(period.startDate)} – ${dateFmt.format(period.endDate)})');
      buf.writeln('──────────────────');
      buf.writeln(
          '💰 إيداعات الصندوق: ${CurrencyFormatter.format(report.totalPoolDeposited, c)}');
      buf.writeln(
          '🧾 إجمالي المصاريف: ${CurrencyFormatter.format(report.totalExpenses, c)}');
      buf.writeln(
          '🏦 المتبقي بالصندوق: ${CurrencyFormatter.format(report.remainingPoolCash, c)}');
      buf.writeln(
          '⚖️ متوسط نصيب الفرد: ${CurrencyFormatter.format(report.evenShare, c)}');
      buf.writeln('──────────────────');
      buf.writeln('👥 *حساب كل عضو:*');
      for (final s in report.memberSummaries) {
        final net = CurrencyFormatter.format(s.netBalance, c, showSign: true);
        buf.writeln(
            '• ${s.member.displayName}: دفع ${CurrencyFormatter.format(s.totalContributed, c)} | نصيبه ${CurrencyFormatter.format(s.evenShare, c)} ($net)');
      }
      buf.writeln('──────────────────');
      buf.writeln('✅ *التصفية النهائية:*');
      if (report.transfers.isEmpty) {
        buf.writeln('الجميع متصفي تماماً! 🎉');
      } else {
        for (final t in report.transfers) {
          final mark = t.isSettled ? '☑️' : '▫️';
          final action = t.isFromPool ? 'يرجع لـ' : 'يدفع لـ';
          buf.writeln(
              '$mark ${t.fromName} $action ${t.toName}: *${CurrencyFormatter.format(t.amount, c)}*');
        }
      }
    } else {
      buf.writeln('🏠 *${group.name} — Expense Summary*');
      buf.writeln(
          '📅 Period: ${period.title} (${dateFmt.format(period.startDate)} – ${dateFmt.format(period.endDate)})');
      buf.writeln('──────────────────');
      buf.writeln(
          '💰 Pool Deposits: ${CurrencyFormatter.format(report.totalPoolDeposited, c)}');
      buf.writeln(
          '🧾 Total Spent: ${CurrencyFormatter.format(report.totalExpenses, c)}');
      buf.writeln(
          '🏦 Remaining Pool: ${CurrencyFormatter.format(report.remainingPoolCash, c)}');
      buf.writeln(
          '⚖️ Avg Share / Person: ${CurrencyFormatter.format(report.evenShare, c)}');
      buf.writeln('──────────────────');
      buf.writeln('👥 *Per-Roommate Breakdown:*');
      for (final s in report.memberSummaries) {
        final net = CurrencyFormatter.format(s.netBalance, c, showSign: true);
        buf.writeln(
            '• ${s.member.displayName}: Paid ${CurrencyFormatter.format(s.totalContributed, c)} | Share ${CurrencyFormatter.format(s.evenShare, c)} ($net)');
      }
      buf.writeln('──────────────────');
      buf.writeln('✅ *Smart Settlement:*');
      if (report.transfers.isEmpty) {
        buf.writeln('Everyone is completely settled up! 🎉');
      } else {
        for (final t in report.transfers) {
          final mark = t.isSettled ? '☑️' : '▫️';
          final action = t.isFromPool ? 'refunds' : 'pays';
          buf.writeln(
              '$mark ${t.fromName} $action ${t.toName}: *${CurrencyFormatter.format(t.amount, c)}*');
        }
      }
    }

    return buf.toString().trim();
  }
}
