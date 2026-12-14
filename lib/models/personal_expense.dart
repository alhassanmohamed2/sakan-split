import 'package:flutter/material.dart';

enum PersonalCategory {
  foodAndCoffee,
  transport,
  shopping,
  subscriptions,
  healthAndGym,
  education,
  entertainment,
  other,
}

extension PersonalCategoryX on PersonalCategory {
  IconData get icon => switch (this) {
        PersonalCategory.foodAndCoffee => Icons.local_cafe_rounded,
        PersonalCategory.transport => Icons.directions_car_rounded,
        PersonalCategory.shopping => Icons.shopping_bag_rounded,
        PersonalCategory.subscriptions => Icons.subscriptions_rounded,
        PersonalCategory.healthAndGym => Icons.fitness_center_rounded,
        PersonalCategory.education => Icons.menu_book_rounded,
        PersonalCategory.entertainment => Icons.sports_esports_rounded,
        PersonalCategory.other => Icons.account_balance_wallet_rounded,
      };

  Color get color => switch (this) {
        PersonalCategory.foodAndCoffee => const Color(0xFFF97316),
        PersonalCategory.transport => const Color(0xFF0EA5E9),
        PersonalCategory.shopping => const Color(0xFFEC4899),
        PersonalCategory.subscriptions => const Color(0xFF8B5CF6),
        PersonalCategory.healthAndGym => const Color(0xFF10B981),
        PersonalCategory.education => const Color(0xFF6366F1),
        PersonalCategory.entertainment => const Color(0xFFF59E0B),
        PersonalCategory.other => const Color(0xFF64748B),
      };
}

class PersonalExpense {
  const PersonalExpense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.note,
    required this.date,
  });

  final String id;
  final String title;
  final double amount;
  final PersonalCategory category;
  final String note;
  final DateTime date;

  PersonalExpense copyWith({
    String? title,
    double? amount,
    PersonalCategory? category,
    String? note,
    DateTime? date,
  }) {
    return PersonalExpense(
      id: id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      note: note ?? this.note,
      date: date ?? this.date,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'category': category.name,
        'note': note,
        'date': date.toIso8601String(),
      };

  factory PersonalExpense.fromJson(Map<String, dynamic> json) {
    final catName = json['category'] as String? ?? 'other';
    return PersonalExpense(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      category: PersonalCategory.values.firstWhere(
        (c) => c.name == catName,
        orElse: () => PersonalCategory.other,
      ),
      note: json['note'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

class PersonalMonthAnalytics {
  const PersonalMonthAnalytics({
    required this.privateSpent,
    required this.apartmentShare,
    required this.includeApartmentShare,
    required this.monthlyBudget,
    required this.expenses,
    required this.categoryTotals,
    required this.dailyAllowanceRemaining,
  });

  final double privateSpent;
  final double apartmentShare;
  final bool includeApartmentShare;
  final double monthlyBudget;
  final List<PersonalExpense> expenses;
  final Map<PersonalCategory, double> categoryTotals;
  final double dailyAllowanceRemaining;

  double get effectiveTotal =>
      includeApartmentShare ? privateSpent + apartmentShare : privateSpent;

  double get remainingBudget => monthlyBudget - effectiveTotal;

  double get budgetUsageRatio =>
      monthlyBudget > 0 ? (effectiveTotal / monthlyBudget) : 0.0;
}
