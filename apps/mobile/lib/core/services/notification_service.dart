// lib/core/services/notification_service.dart
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: _onNotificationTap,
    );
    // Request permissions on Android 13+
    await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
  }

  // ── Android + iOS notification details ────────────────────────────────
  NotificationDetails _details({String? channelId, String? channelName, Color? color}) => NotificationDetails(
    android: AndroidNotificationDetails(
      channelId ?? 'harry_default', channelName ?? 'Harry Reminders',
      importance: Importance.high, priority: Priority.high,
      color: color ?? const Color(0xFF7C3AED),
      styleInformation: const BigTextStyleInformation(''),
    ),
    iOS: const DarwinNotificationDetails(categoryIdentifier: 'HARRY'),
  );

  // ── Immediate notification ─────────────────────────────────────────────
  Future<void> show({required int id, required String title, required String body}) async {
    await _plugin.show(id: id, title: title, body: body, notificationDetails: _details());
  }

  // ── Scheduled notification ─────────────────────────────────────────────
  Future<void> scheduleAt({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? channelId,
    Color? color,
  }) async {
    final tzTime = tz.TZDateTime.from(scheduledTime, tz.local);
    if (tzTime.isBefore(tz.TZDateTime.now(tz.local))) return;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzTime,
      notificationDetails: _details(channelId: channelId, color: color),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  // ── Daily recurring notification ───────────────────────────────────────
  Future<void> scheduleDailyAt({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    Color? color,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) scheduled = scheduled.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduled,
      notificationDetails: _details(color: color),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  // ── Cancel ─────────────────────────────────────────────────────────────
  Future<void> cancel(int id) => _plugin.cancel(id: id);
  Future<void> cancelAll() => _plugin.cancelAll();

  // ── Setup all Harry notifications after onboarding ────────────────────
  Future<void> setupDefaultNotifications() async {
    await cancelAll();
    // Water reminders every 2h from 8am to 10pm
    for (int h = 8; h <= 22; h += 2) {
      await scheduleDailyAt(
        id: 1000 + h, title: '💧 Drink water', body: 'Stay hydrated! Track it in Harry.',
        hour: h, minute: 0, color: const Color(0xFF3B82F6),
      );
    }
    // Evening reflection
    await scheduleDailyAt(
      id: 9999, title: '🌙 Evening reflection', body: 'Harry has your daily summary ready.',
      hour: 22, minute: 0, color: const Color(0xFF7C3AED),
    );
    // Morning plan
    await scheduleDailyAt(
      id: 9998, title: '☀️ Good morning', body: "Harry's prepared your plan for today.",
      hour: 8, minute: 0, color: const Color(0xFFEAB308),
    );
  }

  void _onNotificationTap(NotificationResponse response) {
    // Navigate based on payload
    // Could use a NavigationService or global key here
  }
}