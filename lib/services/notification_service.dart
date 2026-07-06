import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static const int _dailyReminderId = 1001;
  static const int _testReminderId = 1002;
  static const String _dailyReminderChannelId = 'daily_reminders';
  static const String _dailyReminderChannelName = 'Daily reminders';
  static const String _dailyReminderChannelDescription =
      'Reminders to log income and expenses.';

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;
  static bool _timeZoneConfigured = false;

  static bool get _supportsScheduledNotifications =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static Future<void> initialize() async {
    if (!_supportsScheduledNotifications || _initialized) {
      return;
    }

    try {
      await _configureLocalTimeZone();
    } catch (error) {
      debugPrint('Notification timezone setup failed: $error');
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initializationSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );
    await _plugin.initialize(initializationSettings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _dailyReminderChannelId,
        _dailyReminderChannelName,
        description: _dailyReminderChannelDescription,
        importance: Importance.high,
      ),
    );

    _initialized = true;
  }

  static Future<bool> requestPermission() async {
    if (!_supportsScheduledNotifications) {
      return false;
    }
    await initialize();

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await androidPlugin?.requestNotificationsPermission() ?? false;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await iosPlugin?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }

    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final macOSPlugin = _plugin.resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin>();
      return await macOSPlugin?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }

    return false;
  }

  static DateTime nextDailyReminderDateTime({
    required int hour,
    required int minute,
  }) {
    final now = DateTime.now();
    var scheduled = DateTime(
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (!scheduled.isAfter(now)) {
      final selectedCurrentMinute =
          now.hour == hour && now.minute == minute && now.second < 45;
      scheduled = selectedCurrentMinute
          ? now.add(const Duration(seconds: 10))
          : scheduled.add(const Duration(days: 1));
    }

    return scheduled;
  }

  static Future<DateTime?> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    if (!_supportsScheduledNotifications) {
      return null;
    }

    await initialize();
    await _configureLocalTimeZone();
    await cancelDailyReminder();

    final scheduledTime = _nextReminderTime(hour, minute);
    await _plugin.zonedSchedule(
      _dailyReminderId,
      'Time to log your transactions',
      'Add today\'s income and expenses to keep your reports accurate.',
      scheduledTime,
      _reminderNotificationDetails(),
      androidScheduleMode: await _androidScheduleMode(),
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    debugPrint('Daily reminder scheduled for $scheduledTime.');
    return scheduledTime;
  }

  static Future<void> showTestReminder() async {
    if (!_supportsScheduledNotifications) {
      return;
    }

    await initialize();
    await _plugin.show(
      _testReminderId,
      'Notifications are working',
      'This is a test reminder from Dhito.',
      _reminderNotificationDetails(),
    );
  }

  static Future<void> cancelDailyReminder() async {
    if (!_supportsScheduledNotifications) {
      return;
    }

    await initialize();
    await _plugin.cancel(_dailyReminderId);
  }

  static Future<void> _configureLocalTimeZone() async {
    if (_timeZoneConfigured) {
      return;
    }

    tz.initializeTimeZones();
    final localTimeZone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localTimeZone.identifier));
    _timeZoneConfigured = true;
  }

  static tz.TZDateTime _nextReminderTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (!scheduled.isAfter(now)) {
      final selectedCurrentMinute =
          now.hour == hour && now.minute == minute && now.second < 45;
      scheduled = selectedCurrentMinute
          ? now.add(const Duration(seconds: 10))
          : scheduled.add(const Duration(days: 1));
    }

    return scheduled;
  }

  static Future<AndroidScheduleMode> _androidScheduleMode() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final canScheduleExact =
        await androidPlugin?.canScheduleExactNotifications() ?? false;
    return canScheduleExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  static NotificationDetails _reminderNotificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _dailyReminderChannelId,
        _dailyReminderChannelName,
        channelDescription: _dailyReminderChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        ticker: 'Daily reminder',
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
    );
  }
}
