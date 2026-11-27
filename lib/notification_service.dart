import 'dart:math';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// خدمة الإشعارات: تجدول إشعارات يومية بأوقات يحددها المستخدم
/// وبرسائل تحفيزية متنوعة، وتتوقف عند انتهاء الخطة.
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _title = 'عادة'; // عنوان محايد لحماية خصوصية المستخدم
  static const int _daysAhead = 30;
  static const int _completionId = 9999;

  static Future<void> init() async {
    tzdata.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
  }

  static Future<bool> requestPermission() async {
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final androidOk = await androidImpl?.requestNotificationsPermission();

    final iosImpl = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    final iosOk =
        await iosImpl?.requestPermissions(alert: true, badge: true, sound: true);

    return androidOk ?? iosOk ?? true;
  }

  static NotificationDetails _details(String body) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'adah_reminders',
        'تذكيرات عادة',
        channelDescription: 'رسائل تحفيزية وتذكير بالالتزام بالخطة',
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(body),
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  /// إشعار فوري للتجربة.
  static Future<void> showTest(String body) async {
    await _plugin.show(0, _title, body, _details(body));
  }

  /// يعيد جدولة كل الإشعارات للأيام الـ 30 القادمة (أو حتى نهاية الخطة).
  static Future<void> reschedule({
    required bool enabled,
    required int planDays,
    required DateTime? startDate,
    required List<String> times,
    required List<String> messages,
  }) async {
    await _plugin.cancelAll();
    if (!enabled || planDays <= 0 || startDate == null || messages.isEmpty) {
      return;
    }

    final now = tz.TZDateTime.now(tz.local);
    final end = tz.TZDateTime.from(
      startDate.add(Duration(days: planDays)),
      tz.local,
    );
    final rnd = Random();
    var id = 1;

    for (final t in times) {
      final parts = t.split(':');
      final h = int.parse(parts[0]);
      final m = int.parse(parts[1]);

      for (var d = 0; d < _daysAhead; d++) {
        final when = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + d,
          h,
          m,
        );
        if (when.isBefore(now) || when.isAfter(end)) continue;

        final remaining = (end.difference(when).inMinutes / 1440).ceil();
        final msg = messages[rnd.nextInt(messages.length)];
        final body = remaining > 0 ? '$msg\nباقي $remaining يوم على هدفك 💪' : msg;

        await _plugin.zonedSchedule(
          id++,
          _title,
          body,
          when,
          _details(body),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }

    // إشعار التهنئة عند اكتمال الخطة
    if (end.isAfter(now) && end.difference(now).inDays < _daysAhead) {
      const done = 'مبروك! أتممت خطتك بنجاح 🎉 افتح التطبيق وابدأ هدفًا جديدًا.';
      await _plugin.zonedSchedule(
        _completionId,
        _title,
        done,
        end,
        _details(done),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
