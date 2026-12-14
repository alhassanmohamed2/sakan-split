import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/utils/currency_formatter.dart';
import '../models/apartment_group.dart';
import '../models/app_notification.dart';
import '../models/billing_period.dart';
import '../models/expense.dart';
import '../models/house_chore.dart';
import '../models/pool_deposit.dart';
import '../models/settlement.dart';
import '../models/shopping_item.dart';

class FirestoreRepository {
  FirestoreRepository(this._db);

  static const int _maxStoredAlerts = 30;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _groups =>
      _db.collection('groups');

  CollectionReference<Map<String, dynamic>> _periods(String groupId) =>
      _groups.doc(groupId).collection('periods');

  CollectionReference<Map<String, dynamic>> _deposits(
          String groupId, String periodId) =>
      _periods(groupId).doc(periodId).collection('deposits');

  CollectionReference<Map<String, dynamic>> _expenses(
          String groupId, String periodId) =>
      _periods(groupId).doc(periodId).collection('expenses');

  CollectionReference<Map<String, dynamic>> _settlements(
          String groupId, String periodId) =>
      _periods(groupId).doc(periodId).collection('settlements');

  CollectionReference<Map<String, dynamic>> _shopping(String groupId) =>
      _groups.doc(groupId).collection('shopping');

  // --- Streams ---

  Stream<List<ApartmentGroup>> watchUserGroups(String uid) {
    return _groups
        .where('memberIds', arrayContains: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(ApartmentGroup.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<ApartmentGroup?> watchGroup(String groupId) {
    return _groups.doc(groupId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return ApartmentGroup.fromDoc(doc);
    });
  }

  Stream<List<BillingPeriod>> watchPeriods(String groupId) {
    return _periods(groupId)
        .orderBy('startDate', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(BillingPeriod.fromDoc).toList());
  }

  Stream<List<PoolDeposit>> watchDeposits(String groupId, String periodId) {
    return _deposits(groupId, periodId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(PoolDeposit.fromDoc).toList());
  }

  Stream<List<Expense>> watchExpenses(String groupId, String periodId) {
    return _expenses(groupId, periodId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Expense.fromDoc).toList());
  }

  Stream<List<SettlementTransfer>> watchSettlements(
      String groupId, String periodId) {
    return _settlements(groupId, periodId)
        .snapshots()
        .map((snap) => snap.docs.map(SettlementTransfer.fromDoc).toList());
  }

  Stream<List<ShoppingItem>> watchShoppingList(String groupId) {
    return _shopping(groupId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(ShoppingItem.fromDoc).toList());
  }

  // --- Notification Broadcast Helper ---

  Future<void> _appendAlert(String groupId, AppNotification alert) async {
    try {
      final docRef = _groups.doc(groupId);
      await _db.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        if (!snap.exists) return;
        final group = ApartmentGroup.fromDoc(snap);
        final next = [alert, ...group.recentAlerts]
            .take(_maxStoredAlerts)
            .map((a) => a.toMap())
            .toList();
        tx.update(docRef, {'recentAlerts': next});
      });
    } catch (_) {
      // Non-fatal: primary ledger mutation already succeeded.
    }
  }

  Future<void> sendGentleNudge({
    required String groupId,
    required String currency,
    required String senderId,
    required String senderName,
    required SettlementTransfer transfer,
  }) async {
    final amt = CurrencyFormatter.format(transfer.amount, currency);
    final alert = AppNotification(
      id: _db.collection('_').doc().id,
      type: NotificationType.gentleNudge,
      titleEn: '👋 Friendly Reminder',
      titleAr: '👋 تذكير لطيف بالتصفية',
      bodyEn: '$senderName sent a gentle reminder: ${transfer.fromName} → ${transfer.toName} ($amt)',
      bodyAr: '$senderName يذكّرك بلطف بتصفية $amt (${transfer.fromName} ← ${transfer.toName})',
      actorId: senderId,
      actorName: senderName,
      targetUserId: transfer.isFromPool ? null : transfer.fromId,
      createdAt: DateTime.now(),
    );
    await _appendAlert(groupId, alert);
  }

  // --- Group Actions ---

  Future<ApartmentGroup> createGroup({
    required User user,
    required String name,
    required String currency,
    required String initialPeriodTitle,
    required DateTime periodStart,
    required DateTime periodEnd,
  }) async {
    final now = DateTime.now();
    final groupRef = _groups.doc();
    final periodRef = _periods(groupRef.id).doc();
    final inviteCode = _generateInviteCode();

    final displayName = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()
        : (user.email?.split('@').first ?? 'Leader');

    final leader = GroupMember(
      uid: user.uid,
      displayName: displayName,
      email: user.email ?? '',
      role: 'leader',
      joinedAt: now,
    );

    final group = ApartmentGroup(
      id: groupRef.id,
      name: name.trim(),
      currency: currency.trim().toUpperCase(),
      inviteCode: inviteCode,
      leaderId: user.uid,
      memberIds: [user.uid],
      members: {user.uid: leader},
      activePeriodId: periodRef.id,
      createdAt: now,
    );

    final period = BillingPeriod(
      id: periodRef.id,
      title: initialPeriodTitle.trim(),
      startDate: periodStart,
      endDate: periodEnd,
      status: PeriodStatus.active,
      createdAt: now,
    );

    final batch = _db.batch();
    batch.set(groupRef, group.toMap());
    batch.set(periodRef, period.toMap());
    await batch.commit();

    return group;
  }

  Future<ApartmentGroup?> joinGroupByCode({
    required User user,
    required String inviteCode,
  }) async {
    final normalized = inviteCode.trim().toUpperCase();
    final query = await _groups
        .where('inviteCode', isEqualTo: normalized)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;

    final docRef = query.docs.first.reference;
    final displayName = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()
        : (user.email?.split('@').first ?? 'Member');

    bool newlyJoined = false;
    await _db.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists) return;
      final current = ApartmentGroup.fromDoc(snap);
      if (current.memberIds.contains(user.uid)) return;

      newlyJoined = true;
      final member = GroupMember(
        uid: user.uid,
        displayName: displayName,
        email: user.email ?? '',
        role: 'member',
        joinedAt: DateTime.now(),
      );

      tx.update(docRef, {
        'memberIds': FieldValue.arrayUnion([user.uid]),
        'members.${user.uid}': member.toMap(),
      });
    });

    final updated = await docRef.get();
    final group = ApartmentGroup.fromDoc(updated);

    if (newlyJoined) {
      await _appendAlert(
        group.id,
        AppNotification(
          id: _db.collection('_').doc().id,
          type: NotificationType.depositAdded,
          titleEn: '🏠 New Roommate Joined',
          titleAr: '🏠 انضم عضو جديد للشقة',
          bodyEn: '$displayName joined ${group.name}!',
          bodyAr: 'انضم $displayName إلى ${group.name}!',
          actorId: user.uid,
          actorName: displayName,
          createdAt: DateTime.now(),
        ),
      );
    }

    return group;
  }

  // --- House Chores / Turn Rotation ---

  Future<void> addChore({
    required String groupId,
    required String title,
  }) async {
    final docRef = _groups.doc(groupId);
    final newChore = HouseChore(
      id: _db.collection('_').doc().id,
      title: title.trim(),
      currentTurnIndex: 0,
      completedCount: 0,
    );

    await _db.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists) return;
      final group = ApartmentGroup.fromDoc(snap);
      final updated = [...group.chores, newChore];
      tx.update(docRef, {
        'chores': updated.map((c) => c.toMap()).toList(),
      });
    });
  }

  Future<void> rotateChoreTurn({
    required String groupId,
    required String choreId,
    required String completedById,
    required String completedByName,
  }) async {
    final docRef = _groups.doc(groupId);
    String? choreTitle;
    GroupMember? nextAssignee;

    await _db.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists) return;
      final group = ApartmentGroup.fromDoc(snap);
      final members = group.memberList;
      final memberCount = members.length;
      final updated = group.chores.map((c) {
        if (c.id != choreId) return c;
        choreTitle = c.title;
        final rotated = c.rotate(
          memberCount: memberCount,
          completedByName: completedByName,
        );
        if (members.isNotEmpty) {
          nextAssignee = members[rotated.currentTurnIndex % members.length];
        }
        return rotated;
      }).toList();

      final nextAlerts = (choreTitle != null && nextAssignee != null)
          ? [
              AppNotification(
                id: _db.collection('_').doc().id,
                type: NotificationType.choreRotated,
                titleEn: '🔄 Turn Completed: $choreTitle',
                titleAr: '🔄 تم إنجاز: $choreTitle',
                bodyEn:
                    '$completedByName finished $choreTitle. Next turn: ${nextAssignee!.displayName}',
                bodyAr:
                    'أنجز $completedByName ($choreTitle). الدور القادم على: ${nextAssignee!.displayName}',
                actorId: completedById,
                actorName: completedByName,
                targetUserId: nextAssignee!.uid,
                createdAt: DateTime.now(),
              ),
              ...group.recentAlerts,
            ].take(_maxStoredAlerts).map((a) => a.toMap()).toList()
          : null;

      tx.update(docRef, {
        'chores': updated.map((c) => c.toMap()).toList(),
        'recentAlerts': ?nextAlerts,
      });
    });
  }

  Future<void> deleteChore({
    required String groupId,
    required String choreId,
  }) async {
    final docRef = _groups.doc(groupId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists) return;
      final group = ApartmentGroup.fromDoc(snap);
      final updated = group.chores.where((c) => c.id != choreId).toList();
      tx.update(docRef, {
        'chores': updated.map((c) => c.toMap()).toList(),
      });
    });
  }

  // --- Leader Period Actions ---

  Future<void> startNewPeriod({
    required String groupId,
    required String title,
    required DateTime startDate,
    required DateTime endDate,
    String? previousPeriodId,
    List<SettlementTransfer> previousTransfers = const [],
  }) async {
    final now = DateTime.now();
    final newPeriodRef = _periods(groupId).doc();
    final batch = _db.batch();

    if (previousPeriodId != null) {
      batch.update(_periods(groupId).doc(previousPeriodId), {
        'status': PeriodStatus.closed.name,
        'closedAt': Timestamp.fromDate(now),
      });
      for (final t in previousTransfers) {
        batch.set(
          _settlements(groupId, previousPeriodId).doc(t.id),
          t.toMap(),
          SetOptions(merge: true),
        );
      }
    }

    final newPeriod = BillingPeriod(
      id: newPeriodRef.id,
      title: title.trim(),
      startDate: startDate,
      endDate: endDate,
      status: PeriodStatus.active,
      createdAt: now,
    );

    batch.set(newPeriodRef, newPeriod.toMap());
    batch.update(_groups.doc(groupId), {'activePeriodId': newPeriodRef.id});
    await batch.commit();
  }

  Future<void> updatePeriodDates({
    required String groupId,
    required String periodId,
    required String title,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    await _periods(groupId).doc(periodId).update({
      'title': title.trim(),
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
    });
  }

  Future<void> closePeriod({
    required String groupId,
    required String periodId,
    required String periodTitle,
    required String actorId,
    required String actorName,
    required List<SettlementTransfer> finalTransfers,
  }) async {
    final now = DateTime.now();
    final batch = _db.batch();
    batch.update(_periods(groupId).doc(periodId), {
      'status': PeriodStatus.closed.name,
      'closedAt': Timestamp.fromDate(now),
    });
    for (final t in finalTransfers) {
      batch.set(
        _settlements(groupId, periodId).doc(t.id),
        t.toMap(),
        SetOptions(merge: true),
      );
    }
    await batch.commit();

    await _appendAlert(
      groupId,
      AppNotification(
        id: _db.collection('_').doc().id,
        type: NotificationType.periodClosed,
        titleEn: '🔒 Period Closed: $periodTitle',
        titleAr: '🔒 تم إغلاق فترة: $periodTitle',
        bodyEn: '$actorName closed the period. Check your final split settlement!',
        bodyAr: 'قام $actorName بإغلاق الفترة. راجع التصفية النهائية لحسابك!',
        actorId: actorId,
        actorName: actorName,
        createdAt: now,
      ),
    );
  }

  // --- Pool Deposit Actions (Leader) ---

  Future<void> addPoolDeposit({
    required String groupId,
    required String periodId,
    required String currency,
    required double amount,
    required GroupMember contributor,
    required String addedById,
    required String addedByName,
    required String note,
  }) async {
    final ref = _deposits(groupId, periodId).doc();
    final now = DateTime.now();
    final deposit = PoolDeposit(
      id: ref.id,
      amount: amount,
      contributorId: contributor.uid,
      contributorName: contributor.displayName,
      note: note.trim(),
      addedById: addedById,
      createdAt: now,
    );
    await ref.set(deposit.toMap());

    final amt = CurrencyFormatter.format(amount, currency);
    await _appendAlert(
      groupId,
      AppNotification(
        id: _db.collection('_').doc().id,
        type: NotificationType.depositAdded,
        titleEn: '💰 Pool Deposit Added',
        titleAr: '💰 إيداع جديد في الصندوق',
        bodyEn: '${contributor.displayName} added $amt to the Shared Pool',
        bodyAr: 'تمت إضافة $amt في صندوق الشقة باسم ${contributor.displayName}',
        actorId: addedById,
        actorName: addedByName,
        createdAt: now,
      ),
    );
  }

  Future<void> addEqualPoolDepositForAll({
    required String groupId,
    required String periodId,
    required String currency,
    required double amountPerMember,
    required List<GroupMember> members,
    required String addedById,
    required String addedByName,
    required String note,
  }) async {
    final now = DateTime.now();
    final batch = _db.batch();
    for (final member in members) {
      final ref = _deposits(groupId, periodId).doc();
      final deposit = PoolDeposit(
        id: ref.id,
        amount: amountPerMember,
        contributorId: member.uid,
        contributorName: member.displayName,
        note: note.trim(),
        addedById: addedById,
        createdAt: now,
      );
      batch.set(ref, deposit.toMap());
    }
    await batch.commit();

    final perAmt = CurrencyFormatter.format(amountPerMember, currency);
    final totalAmt =
        CurrencyFormatter.format(amountPerMember * members.length, currency);
    await _appendAlert(
      groupId,
      AppNotification(
        id: _db.collection('_').doc().id,
        type: NotificationType.depositAdded,
        titleEn: '💰 Equal Pool Top-Up ($totalAmt)',
        titleAr: '💰 إيداع متساوٍ في الصندوق ($totalAmt)',
        bodyEn: '$addedByName recorded $perAmt per roommate into the Shared Pool',
        bodyAr: 'سجّل $addedByName مبلغ $perAmt لكل عضو في صندوق الشقة',
        actorId: addedById,
        actorName: addedByName,
        createdAt: now,
      ),
    );
  }

  Future<void> deleteDeposit({
    required String groupId,
    required String periodId,
    required String depositId,
  }) async {
    await _deposits(groupId, periodId).doc(depositId).delete();
  }

  Future<void> restoreDeposit({
    required String groupId,
    required String periodId,
    required PoolDeposit deposit,
  }) async {
    await _deposits(groupId, periodId).doc(deposit.id).set(deposit.toMap());
  }

  // --- Expense Actions (Any Member) ---

  Future<void> addExpense({
    required String groupId,
    required String periodId,
    required String currency,
    required String title,
    required double amount,
    required ExpenseCategory category,
    required PaymentSource paymentSource,
    required GroupMember paidBy,
    required String note,
    required DateTime date,
    List<String> participantIds = const [],
  }) async {
    final ref = _expenses(groupId, periodId).doc();
    final now = DateTime.now();
    final cleanTitle = title.trim();
    final expense = Expense(
      id: ref.id,
      title: cleanTitle,
      amount: amount,
      category: category,
      paymentSource: paymentSource,
      paidById: paidBy.uid,
      paidByName: paidBy.displayName,
      note: note.trim(),
      date: date,
      createdAt: now,
      participantIds: participantIds,
    );
    await ref.set(expense.toMap());

    final amt = CurrencyFormatter.format(amount, currency);
    final srcEn =
        paymentSource == PaymentSource.pool ? 'Shared Pool' : 'Out of Pocket';
    final srcAr =
        paymentSource == PaymentSource.pool ? 'من الصندوق' : 'من جيبه';
    await _appendAlert(
      groupId,
      AppNotification(
        id: _db.collection('_').doc().id,
        type: NotificationType.expenseAdded,
        titleEn: '🧾 $cleanTitle ($amt)',
        titleAr: '🧾 $cleanTitle ($amt)',
        bodyEn: '${paidBy.displayName} logged $amt ($srcEn)',
        bodyAr: 'سجّل ${paidBy.displayName} مصروف $amt ($srcAr)',
        actorId: paidBy.uid,
        actorName: paidBy.displayName,
        createdAt: now,
      ),
    );
  }

  Future<void> updateExpense({
    required String groupId,
    required String periodId,
    required String expenseId,
    required String title,
    required double amount,
    required ExpenseCategory category,
    required PaymentSource paymentSource,
    required String note,
    List<String> participantIds = const [],
  }) async {
    await _expenses(groupId, periodId).doc(expenseId).update({
      'title': title.trim(),
      'amount': amount,
      'category': category.name,
      'paymentSource': paymentSource.name,
      'note': note.trim(),
      'participantIds': participantIds,
    });
  }

  Future<void> deleteExpense({
    required String groupId,
    required String periodId,
    required String expenseId,
  }) async {
    await _expenses(groupId, periodId).doc(expenseId).delete();
  }

  Future<void> restoreExpense({
    required String groupId,
    required String periodId,
    required Expense expense,
  }) async {
    await _expenses(groupId, periodId).doc(expense.id).set(expense.toMap());
  }

  // --- Settlement Actions ---

  Future<void> toggleSettlement({
    required String groupId,
    required String periodId,
    required String currency,
    required String actorId,
    required String actorName,
    required SettlementTransfer transfer,
  }) async {
    final nextSettled = !transfer.isSettled;
    final now = DateTime.now();
    final updated = transfer.copyWith(
      isSettled: nextSettled,
      settledAt: nextSettled ? now : null,
    );
    await _settlements(groupId, periodId)
        .doc(transfer.id)
        .set(updated.toMap(), SetOptions(merge: true));

    if (nextSettled) {
      final amt = CurrencyFormatter.format(transfer.amount, currency);
      await _appendAlert(
        groupId,
        AppNotification(
          id: _db.collection('_').doc().id,
          type: NotificationType.settlementPaid,
          titleEn: '✅ Settlement Paid ($amt)',
          titleAr: '✅ تمت تصفية ($amt)',
          bodyEn: '${transfer.fromName} → ${transfer.toName} marked settled by $actorName',
          bodyAr: 'تم تأكيد دفع $amt (${transfer.fromName} ← ${transfer.toName})',
          actorId: actorId,
          actorName: actorName,
          createdAt: now,
        ),
      );
    }
  }

  // --- Shopping List Actions ---

  Future<void> addShoppingItem({
    required String groupId,
    required String name,
    required String quantity,
    required GroupMember addedBy,
  }) async {
    final ref = _shopping(groupId).doc();
    final item = ShoppingItem(
      id: ref.id,
      name: name.trim(),
      quantity: quantity.trim(),
      addedById: addedBy.uid,
      addedByName: addedBy.displayName,
      isBought: false,
      convertedToExpense: false,
      createdAt: DateTime.now(),
    );
    await ref.set(item.toMap());
  }

  Future<void> toggleShoppingItemBought({
    required String groupId,
    required ShoppingItem item,
    required String actorName,
  }) async {
    final next = !item.isBought;
    await _shopping(groupId).doc(item.id).update({
      'isBought': next,
      'boughtByName': next ? actorName : null,
    });
  }

  Future<void> markShoppingItemConverted({
    required String groupId,
    required String itemId,
  }) async {
    await _shopping(groupId).doc(itemId).update({
      'isBought': true,
      'convertedToExpense': true,
    });
  }

  Future<void> deleteShoppingItem({
    required String groupId,
    required String itemId,
  }) async {
    await _shopping(groupId).doc(itemId).delete();
  }

  String _generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random.secure();
    return List.generate(6, (_) => chars[rand.nextInt(chars.length)]).join();
  }
}
