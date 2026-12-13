import 'package:cloud_firestore/cloud_firestore.dart';

enum PeriodStatus { active, closed }

class BillingPeriod {
  const BillingPeriod({
    required this.id,
    required this.title,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.createdAt,
    this.closedAt,
  });

  final String id;
  final String title;
  final DateTime startDate;
  final DateTime endDate;
  final PeriodStatus status;
  final DateTime createdAt;
  final DateTime? closedAt;

  bool get isActive => status == PeriodStatus.active;
  bool get isClosed => status == PeriodStatus.closed;

  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return end.difference(today).inDays;
  }

  double get progress {
    final total = endDate.difference(startDate).inHours;
    if (total <= 0) return 1.0;
    final elapsed = DateTime.now().difference(startDate).inHours;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(endDate),
        'status': status.name,
        'createdAt': Timestamp.fromDate(createdAt),
        'closedAt': closedAt != null ? Timestamp.fromDate(closedAt!) : null,
      };

  factory BillingPeriod.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return BillingPeriod(
      id: doc.id,
      title: data['title'] as String? ?? 'Period',
      startDate: _parseDate(data['startDate']),
      endDate: _parseDate(data['endDate']),
      status: (data['status'] as String?) == 'closed'
          ? PeriodStatus.closed
          : PeriodStatus.active,
      createdAt: _parseDate(data['createdAt']),
      closedAt: data['closedAt'] != null ? _parseDate(data['closedAt']) : null,
    );
  }
}

DateTime _parseDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
  return DateTime.now();
}
