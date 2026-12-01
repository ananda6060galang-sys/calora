import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  bool _canScheduleExactAlarms = false;

  static const String mealChannelId = 'calora_meal_reminders';
  static const String mealChannelName = 'Pengingat Makan Calora';
  static const String mealChannelDesc =
      'Notifikasi pengingat harian untuk mencatat sarapan, makan siang, dan makan malam.';

  /// Resolves an IANA location matching [offset] so `tz.local` mirrors the
  /// device's wall-clock offset instead of remaining UTC.
  @visibleForTesting
  static tz.Location? resolveMatchingLocation(Duration offset) {
    const preferredByOffsetHours = <int, List<String>>{
      7: ['Asia/Jakarta', 'Asia/Bangkok', 'Asia/Ho_Chi_Minh'],
      8: ['Asia/Makassar', 'Asia/Singapore', 'Asia/Kuala_Lumpur'],
      9: ['Asia/Jayapura', 'Asia/Tokyo', 'Asia/Seoul'],
    };

    if (offset.inMinutes % 60 == 0) {
      final preferred = preferredByOffsetHours[offset.inHours];
      if (preferred != null) {
        for (final name in preferred) {
          final loc = tz.timeZoneDatabase.locations[name];
          if (loc != null && loc.currentTimeZone.offset == offset) {
            return loc;
          }
        }
      }
    }

    for (final loc in tz.timeZoneDatabase.locations.values) {
      if (loc.currentTimeZone.offset == offset) {
        return loc;
      }
    }
    return null;
  }

  /// Matches `tz.local` to the device's current UTC offset so scheduled
  /// wall-clock hours match local device time instead of defaulting to UTC.
  void _configureLocalTimeZone() {
    final matched = resolveMatchingLocation(DateTime.now().timeZoneOffset);
    if (matched != null) {
      tz.setLocalLocation(matched);
    }
  }

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      tz.initializeTimeZones();
      _configureLocalTimeZone();

      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notificationsPlugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      if (!kIsWeb && Platform.isAndroid) {
        final androidImpl = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        await androidImpl?.requestNotificationsPermission();
        try {
          _canScheduleExactAlarms =
              await androidImpl?.canScheduleExactNotifications() ?? false;
          if (!_canScheduleExactAlarms) {
            await androidImpl?.requestExactAlarmsPermission();
            _canScheduleExactAlarms =
                await androidImpl?.canScheduleExactNotifications() ?? false;
          }
        } catch (e) {
          debugPrint('Exact alarm capability check note: $e');
        }
      }

      _isInitialized = true;
    } catch (e) {
      debugPrint('NotificationService init error: $e');
    }
  }

  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('Notification tapped with payload: ${response.payload}');
  }

  /// Computes the next occurrence in the device's local wall-clock timezone.
  tz.TZDateTime _nextLocalInstanceOfTime(int hour, int minute) {
    final localNow = DateTime.now();
    var localTarget = DateTime(
      localNow.year,
      localNow.month,
      localNow.day,
      hour,
      minute,
    );
    if (!localTarget.isAfter(localNow)) {
      localTarget = localTarget.add(const Duration(days: 1));
    }
    return tz.TZDateTime.from(localTarget, tz.local);
  }

  /// Schedules or reschedules daily meal reminders
  Future<void> scheduleDailyMealReminder({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    String? payload,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      _configureLocalTimeZone();
      final scheduledDate = _nextLocalInstanceOfTime(hour, minute);

      final androidDetails = AndroidNotificationDetails(
        mealChannelId,
        mealChannelName,
        channelDescription: mealChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        enableVibration: true,
        playSound: true,
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      final scheduleMode = _canScheduleExactAlarms
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;

      await _notificationsPlugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Error scheduling meal reminder (id=$id): $e');
    }
  }

  /// Cancels a specific reminder by ID
  Future<void> cancelReminder(int id) async {
    try {
      await _notificationsPlugin.cancel(id: id);
    } catch (_) {}
  }

  /// Cancels all scheduled reminders
  Future<void> cancelAll() async {
    try {
      await _notificationsPlugin.cancelAll();
    } catch (_) {}
  }

  /// Sends an immediate test notification
  Future<void> showTestNotification({
    required String title,
    required String body,
  }) async {
    if (!_isInitialized) await initialize();

    final androidDetails = AndroidNotificationDetails(
      mealChannelId,
      mealChannelName,
      channelDescription: mealChannelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      id: 9999,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }
}
