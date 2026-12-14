import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../models/apartment_group.dart';
import '../../models/app_notification.dart';
import 'notification_service.dart';

const String kBackgroundSyncTask = 'sakan_closed_app_alert_sync';
const String kPrefActiveUid = 'bg_active_user_uid';
const String kPrefActiveGroupId = 'selected_group_id';

/// Handles Firebase Cloud Messaging push payloads when the app is backgrounded or terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {}

  await LocalNotificationService.instance.initialize(requestPermission: false);
  final prefs = await SharedPreferences.getInstance();
  if (!(prefs.getBool('notifications_enabled') ?? true)) return;
  final isAr = (prefs.getString('app_locale') ?? 'en') == 'ar';

  final title = message.notification?.title ??
      (message.data['title'] as String?) ??
      (isAr ? 'تحديث جديد في الشقة' : 'New Apartment Update');
  final body = message.notification?.body ??
      (message.data['body'] as String?) ??
      '';

  if (body.isNotEmpty || title.isNotEmpty) {
    await LocalNotificationService.instance.showPersonalBudgetAlert(
      id: message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
      title: title,
      body: body,
      isArabic: isAr,
    );
  }
}

/// Headless Android WorkManager entry-point: runs even when the app is completely swiped closed
/// or after device reboot to poll Cloud Firestore for new roommate alerts and push them to the top bar.
@pragma('vm:entry-point')
void sakanBackgroundSyncDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      await Firebase.initializeApp();
      await LocalNotificationService.instance
          .initialize(requestPermission: false);

      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool('notifications_enabled') ?? true;
      if (!enabled) return true;

      final isAr = (prefs.getString('app_locale') ?? 'en') == 'ar';
      final uid = FirebaseAuth.instance.currentUser?.uid ??
          prefs.getString(kPrefActiveUid);
      if (uid == null || uid.isEmpty) return true;

      String? groupId = prefs.getString(kPrefActiveGroupId);
      DocumentSnapshot<Map<String, dynamic>>? groupDoc;

      if (groupId != null && groupId.isNotEmpty) {
        final doc = await FirebaseFirestore.instance
            .collection('groups')
            .doc(groupId)
            .get(const GetOptions(source: Source.serverAndCache));
        if (doc.exists) groupDoc = doc;
      }

      if (groupDoc == null) {
        final query = await FirebaseFirestore.instance
            .collection('groups')
            .where('memberIds', arrayContains: uid)
            .limit(1)
            .get(const GetOptions(source: Source.serverAndCache));
        if (query.docs.isNotEmpty) {
          groupDoc = query.docs.first;
          groupId = groupDoc.id;
        }
      }

      if (groupDoc == null || groupId == null) return true;

      final group = ApartmentGroup.fromDoc(groupDoc);
      final pushedKey = 'notif_pushed_ms_${groupId}_$uid';
      int pushedMs = prefs.getInt(pushedKey) ?? 0;

      if (pushedMs == 0) {
        await prefs.setInt(pushedKey, DateTime.now().millisecondsSinceEpoch);
        return true;
      }

      final freshAlerts = group.recentAlerts.where((AppNotification a) {
        final ms = a.createdAt.millisecondsSinceEpoch;
        return a.actorId != uid && a.isRelevantTo(uid) && ms > pushedMs;
      }).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

      for (final alert in freshAlerts) {
        await LocalNotificationService.instance.showApartmentNotification(
          alert,
          isArabic: isAr,
          requestPermissionIfNeeded: false,
        );
        final ms = alert.createdAt.millisecondsSinceEpoch;
        if (ms > pushedMs) pushedMs = ms;
      }

      if (freshAlerts.isNotEmpty) {
        await prefs.setInt(pushedKey, pushedMs);
      }
    } catch (_) {
      return true;
    }
    return true;
  });
}

class BackgroundNotificationManager {
  const BackgroundNotificationManager._();

  static String? _subscribedTopic;

  static Future<void> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (_) {}

    try {
      await Workmanager().initialize(sakanBackgroundSyncDispatcher);
      await Workmanager().registerPeriodicTask(
        'sakan_periodic_alert_check_v1',
        kBackgroundSyncTask,
        frequency: const Duration(minutes: 15),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        constraints: Constraints(networkType: NetworkType.connected),
      );
    } catch (_) {}
  }

  /// Schedules an expedited background check shortly after the app is backgrounded/closed
  /// and subscribes the device to the apartment's FCM topic.
  static Future<void> bindActiveUserAndGroup({
    required String uid,
    required String groupId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kPrefActiveUid, uid);
    await prefs.setString(kPrefActiveGroupId, groupId);

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    final topic = 'sakan_group_$groupId';
    if (_subscribedTopic != topic) {
      try {
        if (_subscribedTopic != null) {
          await FirebaseMessaging.instance
              .unsubscribeFromTopic(_subscribedTopic!);
        }
        await FirebaseMessaging.instance.subscribeToTopic(topic);
        _subscribedTopic = topic;
      } catch (_) {}
    }
  }

  static Future<void> scheduleQuickFollowUpCheck() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await Workmanager().registerOneOffTask(
        'sakan_quick_bg_check',
        kBackgroundSyncTask,
        initialDelay: const Duration(seconds: 45),
        existingWorkPolicy: ExistingWorkPolicy.replace,
        constraints: Constraints(networkType: NetworkType.connected),
      );
    } catch (_) {}
  }
}
