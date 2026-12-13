import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum ExpenseCategory {
  groceries,
  utilities,
  rent,
  internet,
  cleaning,
  maintenance,
  food,
  other,
}

enum PaymentSource {
  pool,
  outOfPocket,
}

extension ExpenseCategoryX on ExpenseCategory {
  IconData get icon => switch (this) {
        ExpenseCategory.groceries => Icons.shopping_basket_rounded,
        ExpenseCategory.utilities => Icons.bolt_rounded,
        ExpenseCategory.rent => Icons.home_rounded,
        ExpenseCategory.internet => Icons.wifi_rounded,
        ExpenseCategory.cleaning => Icons.cleaning_services_rounded,
        ExpenseCategory.maintenance => Icons.build_rounded,
        ExpenseCategory.food => Icons.restaurant_rounded,
        ExpenseCategory.other => Icons.receipt_long_rounded,
      };

  Color get color => switch (this) {
        ExpenseCategory.groceries => const Color(0xFF10B981),
        ExpenseCategory.utilities => const Color(0xFFF59E0B),
        ExpenseCategory.rent => const Color(0xFF6366F1),
        ExpenseCategory.internet => const Color(0xFF0EA5E9),
        ExpenseCategory.cleaning => const Color(0xFF14B8A6),
        ExpenseCategory.maintenance => const Color(0xFFEF4444),
        ExpenseCategory.food => const Color(0xFFF97316),
        ExpenseCategory.other => const Color(0xFF8B5CF6),
      };
}

class Expense {
  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.paymentSource,
    required this.paidById,
    required this.paidByName,
    required this.note,
    required this.date,
    required this.createdAt,
    this.participantIds = const [],
  });

  final String id;
  final String title;
  final double amount;
  final ExpenseCategory category;
  final PaymentSource paymentSource;
  final String paidById;
  final String paidByName;
  final String note;
  final DateTime date;
  final DateTime createdAt;

  /// Empty list = shared evenly across ALL apartment members.
  /// Non-empty list = shared evenly only among these member UIDs.
  final List<String> participantIds;

  bool get isFromPool => paymentSource == PaymentSource.pool;
  bool get hasCustomParticipants => participantIds.isNotEmpty;

  Map<String, dynamic> toMap() => {
        'title': title,
        'amount': amount,
        'category': category.name,
        'paymentSource': paymentSource.name,
        'paidById': paidById,
        'paidByName': paidByName,
        'note': note,
        'date': Timestamp.fromDate(date),
        'createdAt': Timestamp.fromDate(createdAt),
        'participantIds': participantIds,
      };

  factory Expense.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final catName = data['category'] as String? ?? 'other';
    final srcName = data['paymentSource'] as String? ?? 'outOfPocket';

    return Expense(
      id: doc.id,
      title: data['title'] as String? ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      category: ExpenseCategory.values.firstWhere(
        (c) => c.name == catName,
        orElse: () => ExpenseCategory.other,
      ),
      paymentSource: srcName == PaymentSource.pool.name
          ? PaymentSource.pool
          : PaymentSource.outOfPocket,
      paidById: data['paidById'] as String? ?? '',
      paidByName: data['paidByName'] as String? ?? 'Member',
      note: data['note'] as String? ?? '',
      date: _parseDate(data['date']),
      createdAt: _parseDate(data['createdAt']),
      participantIds:
          List<String>.from(data['participantIds'] as List? ?? const []),
    );
  }
}

DateTime _parseDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return DateTime.now();
}
