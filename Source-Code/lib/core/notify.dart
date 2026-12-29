import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Thin wrapper around flutter_local_notifications.
/// Every call is guarded: on web/desktop/test hosts / when permission is
/// denied it silently no-ops (in-app notification centre still records it).
class NotifyService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'family_hub_channel', 'Family Hub reminders',
      channelDescription: 'Event and chore reminders for Family Hub Board',
      importance: Importance.high, priority: Priority.high,
    ),
  );

  static Future<void> init() async {
    if (_ready || kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      try { tz.setLocalLocation(tz.getLocation(DateTime.now().timeZoneName)); } catch (_) {}
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  static int _idFor(String key) => key.hashCode & 0x7fffffff;

  static Future<void> schedule(String key, String title, String body, DateTime when) async {
    if (!_ready || kIsWeb) return;
    if (when.isBefore(DateTime.now())) return;
    try {
      await _plugin.zonedSchedule(
        id: _idFor(key), title: title, body: body,
        scheduledDate: tz.TZDateTime.from(when, tz.local),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {}
  }

  static Future<void> cancel(String key) async {
    if (!_ready || kIsWeb) return;
    try { await _plugin.cancel(id: _idFor(key)); } catch (_) {}
  }

  static Future<void> showNow(String title, String body) async {
    if (!_ready || kIsWeb) return;
    try {
      await _plugin.show(id: DateTime.now().microsecondsSinceEpoch & 0x7fffffff, title: title, body: body, notificationDetails: _details);
    } catch (_) {}
  }
}
