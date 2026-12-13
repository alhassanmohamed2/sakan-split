import 'package:cloud_firestore/cloud_firestore.dart';

class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.addedById,
    required this.addedByName,
    required this.isBought,
    required this.convertedToExpense,
    required this.createdAt,
    this.boughtByName,
  });

  final String id;
  final String name;
  final String quantity;
  final String addedById;
  final String addedByName;
  final bool isBought;
  final String? boughtByName;
  final bool convertedToExpense;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
        'name': name,
        'quantity': quantity,
        'addedById': addedById,
        'addedByName': addedByName,
        'isBought': isBought,
        'boughtByName': boughtByName,
        'convertedToExpense': convertedToExpense,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory ShoppingItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return ShoppingItem(
      id: doc.id,
      name: data['name'] as String? ?? '',
      quantity: data['quantity'] as String? ?? '',
      addedById: data['addedById'] as String? ?? '',
      addedByName: data['addedByName'] as String? ?? 'Member',
      isBought: data['isBought'] as bool? ?? false,
      boughtByName: data['boughtByName'] as String?,
      convertedToExpense: data['convertedToExpense'] as bool? ?? false,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}
