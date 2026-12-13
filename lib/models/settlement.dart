import 'package:cloud_firestore/cloud_firestore.dart';

class SettlementTransfer {
  const SettlementTransfer({
    required this.id,
    required this.fromId,
    required this.fromName,
    required this.toId,
    required this.toName,
    required this.amount,
    this.isSettled = false,
    this.settledAt,
  });

  static const String poolEntityId = '__SHARED_POOL__';

  final String id;
  final String fromId;
  final String fromName;
  final String toId;
  final String toName;
  final double amount;
  final bool isSettled;
  final DateTime? settledAt;

  bool get isFromPool => fromId == poolEntityId;
  bool get isToPool => toId == poolEntityId;

  SettlementTransfer copyWith({bool? isSettled, DateTime? settledAt}) {
    return SettlementTransfer(
      id: id,
      fromId: fromId,
      fromName: fromName,
      toId: toId,
      toName: toName,
      amount: amount,
      isSettled: isSettled ?? this.isSettled,
      settledAt: settledAt ?? this.settledAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'fromId': fromId,
        'fromName': fromName,
        'toId': toId,
        'toName': toName,
        'amount': amount,
        'isSettled': isSettled,
        'settledAt': settledAt != null ? Timestamp.fromDate(settledAt!) : null,
      };

  factory SettlementTransfer.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return SettlementTransfer(
      id: doc.id,
      fromId: data['fromId'] as String? ?? '',
      fromName: data['fromName'] as String? ?? '',
      toId: data['toId'] as String? ?? '',
      toName: data['toName'] as String? ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      isSettled: data['isSettled'] as bool? ?? false,
      settledAt: data['settledAt'] is Timestamp
          ? (data['settledAt'] as Timestamp).toDate()
          : null,
    );
  }
}
