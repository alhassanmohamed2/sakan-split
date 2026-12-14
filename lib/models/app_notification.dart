import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum NotificationType {
  expenseAdded,
  depositAdded,
  periodClosed,
  settlementPaid,
  choreRotated,
  gentleNudge,
  budgetAlert,
}

extension NotificationTypeX on NotificationType {
  IconData get icon => switch (this) {
        NotificationType.expenseAdded => Icons.receipt_long_rounded,
        NotificationType.depositAdded => Icons.savings_rounded,
        NotificationType.periodClosed => Icons.lock_clock_rounded,
        NotificationType.settlementPaid => Icons.check_circle_rounded,
        NotificationType.choreRotated => Icons.autorenew_rounded,
        NotificationType.gentleNudge => Icons.waving_hand_rounded,
        NotificationType.budgetAlert => Icons.warning_amber_rounded,
      };

  Color get color => switch (this) {
        NotificationType.expenseAdded => const Color(0xFF0EA5E9),
        NotificationType.depositAdded => const Color(0xFF10B981),
        NotificationType.periodClosed => const Color(0xFF6366F1),
        NotificationType.settlementPaid => const Color(0xFF10B981),
        NotificationType.choreRotated => const Color(0xFF14B8A6),
        NotificationType.gentleNudge => const Color(0xFFF59E0B),
        NotificationType.budgetAlert => const Color(0xFFF43F5E),
      };
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.titleEn,
    required this.titleAr,
    required this.bodyEn,
    required this.bodyAr,
    required this.actorId,
    required this.actorName,
    required this.createdAt,
    this.targetUserId,
  });

  final String id;
  final NotificationType type;
  final String titleEn;
  final String titleAr;
  final String bodyEn;
  final String bodyAr;
  final String actorId;
  final String actorName;
  final String? targetUserId;
  final DateTime createdAt;

  String title(bool isArabic) => isArabic ? titleAr : titleEn;
  String body(bool isArabic) => isArabic ? bodyAr : bodyEn;

  bool isRelevantTo(String uid) =>
      targetUserId == null || targetUserId == uid || actorId == uid;

  bool isDirectedAt(String uid) => targetUserId == uid;

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type.name,
        'titleEn': titleEn,
        'titleAr': titleAr,
        'bodyEn': bodyEn,
        'bodyAr': bodyAr,
        'actorId': actorId,
        'actorName': actorName,
        'targetUserId': targetUserId,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    final typeName = map['type'] as String? ?? 'expenseAdded';
    final rawDate = map['createdAt'];
    return AppNotification(
      id: map['id'] as String? ?? '',
      type: NotificationType.values.firstWhere(
        (t) => t.name == typeName,
        orElse: () => NotificationType.expenseAdded,
      ),
      titleEn: map['titleEn'] as String? ?? '',
      titleAr: map['titleAr'] as String? ?? '',
      bodyEn: map['bodyEn'] as String? ?? '',
      bodyAr: map['bodyAr'] as String? ?? '',
      actorId: map['actorId'] as String? ?? '',
      actorName: map['actorName'] as String? ?? '',
      targetUserId: map['targetUserId'] as String?,
      createdAt: rawDate is Timestamp
          ? rawDate.toDate()
          : (rawDate is String
              ? (DateTime.tryParse(rawDate) ?? DateTime.now())
              : DateTime.now()),
    );
  }
}
