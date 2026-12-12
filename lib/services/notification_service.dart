import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Wraps the local-notifications plugin so the rest of the app stays simple.
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String channelId = 'habit_reminders';
  static const String _channelName = 'Habit reminders';
  static const String _channelDescription =
      'Reminders for your scheduled habits';

  final FlutterLocalNotificationsPlugin _plugin;

  /// One place for the channel and importance, so every notification matches.
  NotificationDetails _details() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
  }

  AndroidFlutterLocalNotificationsPlugin? get _android {
    return _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
  }

  /// Prepares time zones, the plugin and the Android channel.
  Future<void> init() async {
    try {
      tz.initializeTimeZones();
      try {
        // Newer flutter_timezone returns an object, not a plain String.
        final TimezoneInfo info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        // Keep the default timezone and carry on.
      }

      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(
        settings: const InitializationSettings(android: androidSettings),
      );

      await _android?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.high,
        ),
      );
    } catch (_) {
      // A notification problem must never stop the app from starting.
    }
  }

  /// Whether the system currently allows HabitFlow notifications.
  Future<bool> areEnabled() async {
    try {
      final bool? enabled = await _android?.areNotificationsEnabled();
      return enabled ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Asks for the Android 13+ notification permission.
  Future<bool> requestPermission() async {
    try {
      final bool? granted = await _android?.requestNotificationsPermission();
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Shows a notification right away (used by the test button).
  Future<void> showNow({required String title, required String body}) async {
    await _plugin.show(
      id: 1,
      title: title,
      body: body,
      notificationDetails: _details(),
    );
  }

  /// Schedules a test notification after [delay].
  /// Inexact scheduling needs no special alarm permission; Android may
  /// deliver it a few minutes late, which is fine for habit reminders.
  Future<void> scheduleTestIn(Duration delay) async {
    await _plugin.zonedSchedule(
      id: 2,
      scheduledDate: tz.TZDateTime.now(tz.local).add(delay),
      notificationDetails: _details(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: 'HabitFlow test',
      body: 'Scheduled notifications are working.',
    );
  }
}
