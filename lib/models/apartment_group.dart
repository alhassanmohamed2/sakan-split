import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_notification.dart';
import 'house_chore.dart';

class GroupMember {
  const GroupMember({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.role,
    required this.joinedAt,
  });

  final String uid;
  final String displayName;
  final String email;
  final String role; // 'leader' or 'member'
  final DateTime joinedAt;

  bool get isLeader => role == 'leader';

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'role': role,
        'joinedAt': Timestamp.fromDate(joinedAt),
      };

  factory GroupMember.fromMap(Map<String, dynamic> map) {
    return GroupMember(
      uid: map['uid'] as String? ?? '',
      displayName: map['displayName'] as String? ?? 'Member',
      email: map['email'] as String? ?? '',
      role: map['role'] as String? ?? 'member',
      joinedAt: _parseDate(map['joinedAt']),
    );
  }
}

class ApartmentGroup {
  const ApartmentGroup({
    required this.id,
    required this.name,
    required this.currency,
    required this.inviteCode,
    required this.leaderId,
    required this.memberIds,
    required this.members,
    required this.createdAt,
    this.activePeriodId,
    this.chores = const [],
    this.recentAlerts = const [],
  });

  final String id;
  final String name;
  final String currency;
  final String inviteCode;
  final String leaderId;
  final List<String> memberIds;
  final Map<String, GroupMember> members;
  final String? activePeriodId;
  final DateTime createdAt;
  final List<HouseChore> chores;
  final List<AppNotification> recentAlerts;

  bool isLeader(String uid) => leaderId == uid;

  List<GroupMember> get memberList {
    final list = members.values.toList();
    list.sort((a, b) {
      if (a.isLeader && !b.isLeader) return -1;
      if (!a.isLeader && b.isLeader) return 1;
      return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
    });
    return list;
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'currency': currency,
        'inviteCode': inviteCode,
        'leaderId': leaderId,
        'memberIds': memberIds,
        'members': members.map((k, v) => MapEntry(k, v.toMap())),
        'activePeriodId': activePeriodId,
        'createdAt': Timestamp.fromDate(createdAt),
        'chores': chores.map((c) => c.toMap()).toList(),
        'recentAlerts': recentAlerts.map((a) => a.toMap()).toList(),
      };

  factory ApartmentGroup.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final rawMembers = data['members'] as Map<String, dynamic>? ?? {};
    final parsedMembers = <String, GroupMember>{};
    rawMembers.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        parsedMembers[key] = GroupMember.fromMap(value);
      }
    });

    final rawChores = data['chores'] as List? ?? const [];
    final parsedChores = rawChores
        .whereType<Map<String, dynamic>>()
        .map(HouseChore.fromMap)
        .toList();

    final rawAlerts = data['recentAlerts'] as List? ?? const [];
    final parsedAlerts = rawAlerts
        .whereType<Map<String, dynamic>>()
        .map(AppNotification.fromMap)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return ApartmentGroup(
      id: doc.id,
      name: data['name'] as String? ?? 'My Apartment',
      currency: data['currency'] as String? ?? 'EGP',
      inviteCode: data['inviteCode'] as String? ?? '',
      leaderId: data['leaderId'] as String? ?? '',
      memberIds: List<String>.from(data['memberIds'] as List? ?? const []),
      members: parsedMembers,
      activePeriodId: data['activePeriodId'] as String?,
      createdAt: _parseDate(data['createdAt']),
      chores: parsedChores,
      recentAlerts: parsedAlerts,
    );
  }
}

DateTime _parseDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
  return DateTime.now();
}
