import 'package:cloud_firestore/cloud_firestore.dart';

class PoolDeposit {
  const PoolDeposit({
    required this.id,
    required this.amount,
    required this.contributorId,
    required this.contributorName,
    required this.note,
    required this.addedById,
    required this.createdAt,
  });

  final String id;
  final double amount;
  final String contributorId;
  final String contributorName;
  final String note;
  final String addedById;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
        'amount': amount,
        'contributorId': contributorId,
        'contributorName': contributorName,
        'note': note,
        'addedById': addedById,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory PoolDeposit.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return PoolDeposit(
      id: doc.id,
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      contributorId: data['contributorId'] as String? ?? '',
      contributorName: data['contributorName'] as String? ?? 'Member',
      note: data['note'] as String? ?? '',
      addedById: data['addedById'] as String? ?? '',
      createdAt: _parseDate(data['createdAt']),
    );
  }
}

DateTime _parseDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return DateTime.now();
}
