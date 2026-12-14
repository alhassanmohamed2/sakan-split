import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../models/app_notification.dart';

class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  static const String headsUpChannelId = 'sakan_heads_up_v2';
  static const String walletChannelId = 'sakan_wallet_heads_up_v2';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize({bool requestPermission = true}) async {
    if (_initialized || kIsWeb) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const linuxSettings =
          LinuxInitializationSettings(defaultActionName: 'Open');
      const initSettings = InitializationSettings(
        android: androidSettings,
        linux: linuxSettings,
      );

      await _plugin.initialize(settings: initSettings);

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

        // Explicitly register Importance.max channels so Android always shows
        // top-bar heads-up pop-up banners with sound & vibration.
        await androidImpl?.createNotificationChannel(
          const AndroidNotificationChannel(
            headsUpChannelId,
            'Apartment Activity & Alerts',
            description:
                'Heads-up top-bar notifications for expenses, deposits, and settlements',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            showBadge: true,
          ),
        );
        await androidImpl?.createNotificationChannel(
          const AndroidNotificationChannel(
            walletChannelId,
            'Personal Wallet Budget Alerts',
            description:
                'Heads-up top-bar notifications for monthly personal budget limits',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            showBadge: true,
          ),
        );

        if (requestPermission) {
          await androidImpl?.requestNotificationsPermission();
        }
      }
      _initialized = true;
    } catch (_) {
      // Safe fallback in unit test environments without platform channels.
    }
  }

  Future<void> showApartmentNotification(
    AppNotification alert, {
    required bool isArabic,
    bool requestPermissionIfNeeded = false,
  }) async {
    if (!_initialized) {
      await initialize(requestPermission: requestPermissionIfNeeded);
    }
    if (!_initialized) return;

    final title = alert.title(isArabic);
    final body = alert.body(isArabic);

    final androidDetails = AndroidNotificationDetails(
      headsUpChannelId,
      isArabic ? 'نشاط الشقة المشتركة' : 'Apartment Activity & Alerts',
      channelDescription: isArabic
          ? 'إشعارات المصاريف والإيداعات والتصفية بين أعضاء الشقة'
          : 'Real-time updates for expenses, pool deposits, and settlements',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      ticker: title,
      styleInformation: BigTextStyleInformation(body, contentTitle: title),
    );

    await _plugin.show(
      id: alert.id.hashCode & 0x7fffffff,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: androidDetails),
    );
  }

  Future<void> showPersonalBudgetAlert({
    required int id,
    required String title,
    required String body,
    required bool isArabic,
  }) async {
    if (!_initialized) await initialize();
    if (!_initialized) return;

    final androidDetails = AndroidNotificationDetails(
      walletChannelId,
      isArabic ? 'تنبيهات محفظتي الشخصية' : 'Personal Wallet Budget Alerts',
      channelDescription: isArabic
          ? 'تنبيهات الميزانية الشهرية للمصاريف الشخصية'
          : 'Monthly budget threshold alerts for your private wallet',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      ticker: title,
      styleInformation: BigTextStyleInformation(body, contentTitle: title),
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: androidDetails),
    );
  }

  Future<void> showTestHeadsUpNotification({required bool isArabic}) async {
    await showPersonalBudgetAlert(
      id: DateTime.now().millisecondsSinceEpoch & 0x7fffffff,
      title: isArabic
          ? '🔔 إشعارات سكن سبليت تعمل بنجاح!'
          : '🔔 SakanSplit Top-Bar Notifications Active!',
      body: isArabic
          ? 'سيظهر لك أي مصروف أو إيداع أو تذكير جديد في أعلى الشاشة حتى عند إغلاق التطبيق.'
          : 'New apartment expenses, deposits, and reminders will pop up at the top bar even when closed.',
      isArabic: isArabic,
    );
  }
}
