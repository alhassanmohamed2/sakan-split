import 'package:cloud_firestore/cloud_firestore.dart';

class HouseChore {
  const HouseChore({
    required this.id,
    required this.title,
    required this.currentTurnIndex,
    required this.completedCount,
    this.lastCompletedBy,
    this.lastCompletedAt,
  });

  final String id;
  final String title;
  final int currentTurnIndex;
  final int completedCount;
  final String? lastCompletedBy;
  final DateTime? lastCompletedAt;

  HouseChore rotate({
    required int memberCount,
    required String completedByName,
  }) {
    final safeCount = memberCount <= 0 ? 1 : memberCount;
    return HouseChore(
      id: id,
      title: title,
      currentTurnIndex: (currentTurnIndex + 1) % safeCount,
      completedCount: completedCount + 1,
      lastCompletedBy: completedByName,
      lastCompletedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'currentTurnIndex': currentTurnIndex,
        'completedCount': completedCount,
        'lastCompletedBy': lastCompletedBy,
        'lastCompletedAt': lastCompletedAt != null
            ? Timestamp.fromDate(lastCompletedAt!)
            : null,
      };

  factory HouseChore.fromMap(Map<String, dynamic> map) {
    final rawDate = map['lastCompletedAt'];
    return HouseChore(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      currentTurnIndex: (map['currentTurnIndex'] as num?)?.toInt() ?? 0,
      completedCount: (map['completedCount'] as num?)?.toInt() ?? 0,
      lastCompletedBy: map['lastCompletedBy'] as String?,
      lastCompletedAt: rawDate is Timestamp ? rawDate.toDate() : null,
    );
  }
}
