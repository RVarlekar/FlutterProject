import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../models/document.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    const androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );
    if (!kIsWeb && Platform.isAndroid) {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestExactAlarmsPermission();
    }
    _initialized = true;
  }

  static int _idFor(String docId, int daysBefore) =>
      (docId.hashCode ^ daysBefore).abs() % 2147483647;

  static Future<void> scheduleFor(DocumentItem doc) async {
    if (kIsWeb) return;
    await cancelFor(doc.id);
    final now = DateTime.now();
    for (final daysBefore in doc.reminderDaysBefore) {
      final fireDate = doc.expiryDate.subtract(Duration(days: daysBefore));
      final fireAt = DateTime(fireDate.year, fireDate.month, fireDate.day, 9);
      if (fireAt.isBefore(now)) continue;
      final id = _idFor(doc.id, daysBefore);
      final title = daysBefore == 0
          ? '${doc.title} expires today'
          : '${doc.title} expires in $daysBefore day${daysBefore == 1 ? '' : 's'}';
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          'Tap to view or renew ${doc.type.label}',
          tz.TZDateTime.from(fireAt, tz.local),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'doc_expiry',
              'Document Expiry Reminders',
              channelDescription: 'Reminders before documents expire',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: doc.id,
        );
      } catch (_) {}
    }
  }

  static Future<void> cancelFor(String docId) async {
    if (kIsWeb) return;
    for (final d in const [60, 30, 14, 7, 3, 1, 0]) {
      await _plugin.cancel(_idFor(docId, d));
    }
  }

  static Future<void> cancelAll() async {
    if (kIsWeb) return;
    await _plugin.cancelAll();
  }
}
