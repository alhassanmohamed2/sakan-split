import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/notification_service.dart';
import '../../models/app_notification.dart';
import '../../providers/app_providers.dart';
import '../../providers/notification_provider.dart';
import '../../providers/settings_provider.dart';
import '../widgets/ux_feedback_widgets.dart';

class NotificationsSheet extends ConsumerStatefulWidget {
  const NotificationsSheet({super.key, required this.currentUserId});

  final String currentUserId;

  static Future<void> show(
    BuildContext context, {
    required String currentUserId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => NotificationsSheet(currentUserId: currentUserId),
    );
  }

  @override
  ConsumerState<NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends ConsumerState<NotificationsSheet> {
  bool _onlyForMe = false;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final group = ref.watch(activeGroupProvider);
    final settings = ref.watch(settingsProvider);
    final feed = ref.watch(notificationFeedProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);

    final allAlerts = (group?.recentAlerts ?? const [])
        .where((a) => a.isRelevantTo(widget.currentUserId))
        .toList();
    final filtered = _onlyForMe
        ? allAlerts
            .where((a) => a.isDirectedAt(widget.currentUserId))
            .toList()
        : allAlerts;

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.notifications,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (unreadCount > 0)
                    TextButton.icon(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(notificationFeedProvider.notifier)
                            .markAllAsRead();
                      },
                      icon: const Icon(Icons.done_all_rounded, size: 18),
                      label: Text(s.markAllRead),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // Push Notification Toggle Card + Test Top-Bar Banner Button
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      value: settings.notificationsEnabled,
                      onChanged: (_) {
                        HapticFeedback.selectionClick();
                        ref
                            .read(settingsProvider.notifier)
                            .toggleNotifications();
                      },
                      secondary: Icon(
                        settings.notificationsEnabled
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_off_outlined,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(
                        s.enableNotifications,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      dense: true,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            LocalNotificationService.instance
                                .showTestHeadsUpNotification(
                                    isArabic: s.isArabic);
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 38),
                          ),
                          icon: const Icon(Icons.notifications_rounded,
                              size: 16),
                          label: Text(
                            s.isArabic
                                ? 'تجربة ظهور الإشعار في أعلى الهاتف'
                                : 'Test Top-Bar Phone Notification',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: false,
                    icon: const Icon(Icons.list_rounded, size: 18),
                    label: Text(s.filterAllAlerts),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: const Icon(Icons.waving_hand_rounded, size: 18),
                    label: Text(s.filterForMe),
                  ),
                ],
                selected: {_onlyForMe},
                onSelectionChanged: (val) =>
                    setState(() => _onlyForMe = val.first),
              ),
              const SizedBox(height: 12),

              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: EmptyStateCard(
                          icon: Icons.notifications_none_rounded,
                          title: s.noNotificationsYet,
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final a = filtered[index];
                          final isUnread = a.actorId != widget.currentUserId &&
                              a.createdAt.millisecondsSinceEpoch >
                                  feed.lastSeenMs;
                          final isForMe =
                              a.isDirectedAt(widget.currentUserId);

                          return Card(
                            color: isUnread
                                ? theme.colorScheme.primary
                                    .withValues(alpha: 0.08)
                                : null,
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color:
                                          a.type.color.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      a.type.icon,
                                      color: a.type.color,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                a.title(s.isArabic),
                                                style: theme
                                                    .textTheme.titleSmall
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            if (isForMe)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 7,
                                                        vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: a.type.color
                                                      .withValues(alpha: 0.16),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  s.forYouBadge,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w800,
                                                    color: a.type.color,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          a.body(s.isArabic),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: theme
                                                .colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          DateFormat('d MMM, HH:mm')
                                              .format(a.createdAt),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: theme
                                                .colorScheme.onSurfaceVariant
                                                .withValues(alpha: 0.7),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isUnread)
                                    Container(
                                      width: 8,
                                      height: 8,
                                      margin: const EdgeInsetsDirectional.only(
                                          start: 6, top: 6),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
