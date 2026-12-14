import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/services/background_notification_worker.dart';
import '../core/services/notification_service.dart';
import '../models/app_notification.dart';
import 'app_providers.dart';
import 'settings_provider.dart';

class NotificationFeedState {
  const NotificationFeedState({
    this.lastSeenMs = 0,
    this.lastPushedMs = 0,
    this.initialized = false,
  });

  final int lastSeenMs;
  final int lastPushedMs;
  final bool initialized;

  NotificationFeedState copyWith({
    int? lastSeenMs,
    int? lastPushedMs,
    bool? initialized,
  }) {
    return NotificationFeedState(
      lastSeenMs: lastSeenMs ?? this.lastSeenMs,
      lastPushedMs: lastPushedMs ?? this.lastPushedMs,
      initialized: initialized ?? this.initialized,
    );
  }
}

class NotificationFeedNotifier extends Notifier<NotificationFeedState> {
  static const _seenPrefix = 'notif_seen_ms_';
  static const _pushedPrefix = 'notif_pushed_ms_';

  @override
  NotificationFeedState build() {
    final group = ref.watch(activeGroupProvider);
    final user = ref.watch(authStateProvider).value;
    if (group != null && user != null) {
      BackgroundNotificationManager.bindActiveUserAndGroup(
        uid: user.uid,
        groupId: group.id,
      );
      _syncGroupNotifications(group.id, user.uid, group.recentAlerts);
    }
    return const NotificationFeedState();
  }

  Future<void> _syncGroupNotifications(
    String groupId,
    String currentUid,
    List<AppNotification> alerts,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final seenKey = '$_seenPrefix${groupId}_$currentUid';
    final pushedKey = '$_pushedPrefix${groupId}_$currentUid';

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    int seenMs = prefs.getInt(seenKey) ?? 0;
    int pushedMs = prefs.getInt(pushedKey) ?? 0;

    // On very first open for a group, baseline `pushedMs` to `now` so historical
    // alerts don't flood the Android status bar, while keeping recent unread count.
    if (pushedMs == 0) {
      pushedMs = nowMs;
      await prefs.setInt(pushedKey, pushedMs);
    }

    final settings = ref.read(settingsProvider);
    if (settings.notificationsEnabled) {
      final freshAlerts = alerts.where((a) {
        final ms = a.createdAt.millisecondsSinceEpoch;
        return a.actorId != currentUid &&
            a.isRelevantTo(currentUid) &&
            ms > pushedMs;
      }).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

      for (final alert in freshAlerts) {
        await LocalNotificationService.instance.showApartmentNotification(
          alert,
          isArabic: settings.isArabic,
        );
        final ms = alert.createdAt.millisecondsSinceEpoch;
        if (ms > pushedMs) pushedMs = ms;
      }
      if (freshAlerts.isNotEmpty) {
        await prefs.setInt(pushedKey, pushedMs);
      }
    }

    state = NotificationFeedState(
      lastSeenMs: seenMs,
      lastPushedMs: pushedMs,
      initialized: true,
    );
  }

  Future<void> markAllAsRead() async {
    final group = ref.read(activeGroupProvider);
    final user = ref.read(authStateProvider).value;
    if (group == null || user == null) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final latestAlertMs = group.recentAlerts.isEmpty
        ? nowMs
        : group.recentAlerts.first.createdAt.millisecondsSinceEpoch;
    final targetMs = latestAlertMs > nowMs ? latestAlertMs : nowMs;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('$_seenPrefix${group.id}_${user.uid}', targetMs);
    state = state.copyWith(lastSeenMs: targetMs);
  }
}

final notificationFeedProvider =
    NotifierProvider<NotificationFeedNotifier, NotificationFeedState>(
        NotificationFeedNotifier.new);

final unreadNotificationCountProvider = Provider<int>((ref) {
  final group = ref.watch(activeGroupProvider);
  final user = ref.watch(authStateProvider).value;
  final feed = ref.watch(notificationFeedProvider);
  if (group == null || user == null || !feed.initialized) return 0;

  return group.recentAlerts.where((a) {
    return a.actorId != user.uid &&
        a.isRelevantTo(user.uid) &&
        a.createdAt.millisecondsSinceEpoch > feed.lastSeenMs;
  }).length;
});
