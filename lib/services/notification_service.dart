import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:isar/isar.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../l10n/l10n.dart';
import '../models/daily_activity.dart';
import '../models/walk_session.dart';
import 'reminder_schedule.dart';
import 'settings_repository.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// Günlük hatırlatmalar bu kimlikten başlayarak art arda kurulur.
  static const int firstReminderId = 1001;
  static const int reminderDays = 14;

  /// Ekran görüntüsü testinde izin penceresi çıkmasın diye kapatılır.
  static bool disabled = false;

  static String get reminderTitle => t('Bugünkü adım hedefin seni bekliyor 👟');
  static String get reminderBody =>
      t('Serini korumak için kısa bir yürüyüşe ne dersin?');

  Future<void> init() async {
    tzdata.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(android: android, iOS: ios);
    await _plugin.initialize(settings);
  }

  /// iOS/Android 13+ bildirim izni ister. İzin zaten verildiyse ya da
  /// reddedildiyse sistem soruyu tekrar göstermez.
  Future<bool> requestPermissions() async {
    if (disabled) return false;
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    final iosGranted = await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final androidGranted =
        await android?.requestNotificationsPermission();

    return iosGranted ?? androidGranted ?? true;
  }

  NotificationDetails get _details => NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder',
          t('Günlük Hatırlatma'),
          channelDescription: t('Yürüyüş ve seri hatırlatmaları'),
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      );

  /// Bugün yürüyüş kaydedildiyse ya da adım hedefi tutturulduysa bugünkü
  /// hatırlatmayı atlar; sonraki [reminderDays] günün her biri için birer
  /// hatırlatma kurar. Saat ve açık/kapalı ayarı kullanıcının ayarından
  /// okunur. Uygulama her açılıp kapandığında yeniden hesaplanır.
  Future<void> syncReminderWithTodayActivity(Isar isar) async {
    if (disabled) return;
    try {
      final settings = await SettingsRepository(isar).reminder();
      if (!settings.enabled) {
        await cancelDailyReminder();
        return;
      }

      final now = DateTime.now();
      final startOfToday = DateTime(now.year, now.month, now.day);
      final endOfToday = DateTime(now.year, now.month, now.day + 1);

      final hasWalkToday = await isar.walkSessions
              .filter()
              .isActiveEqualTo(false)
              .startTimeBetween(startOfToday, endOfToday)
              .findFirst() !=
          null;

      final dailyActivity = await isar.dailyActivitys
          .filter()
          .dateEqualTo(startOfToday)
          .findFirst();
      final hasReachedGoal = dailyActivity?.goalReached ?? false;

      await cancelDailyReminder();

      final times = reminderTimes(
        now: now,
        completedToday: hasWalkToday || hasReachedGoal,
        days: reminderDays,
        hour: settings.hour,
        minute: settings.minute,
      );
      for (var i = 0; i < times.length; i++) {
        await _plugin.zonedSchedule(
          firstReminderId + i,
          reminderTitle,
          reminderBody,
          // Yerel an UTC'ye çevrilir; telefonun saat dilimini aramaya gerek kalmaz.
          tz.TZDateTime.from(times[i], tz.UTC),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e, stack) {
      // Hatırlatma kurulamazsa uygulama çalışmaya devam eder; neden günlükte kalır.
      debugPrint('Hatırlatma kurulamadı: $e\n$stack');
    }
  }

  Future<void> cancelDailyReminder() async {
    // Eski sürümün her gün tekrarlayan bildirimi de 1001'deydi; o da burada silinir.
    for (var i = 0; i < reminderDays; i++) {
      await _plugin.cancel(firstReminderId + i);
    }
  }

  /// Hemen test bildirimi (butona bas, doğru çalışıyor mu gör).
  Future<void> showTestNow() async {
    await _plugin.show(
      2002,
      reminderTitle,
      reminderBody,
      _details,
    );
  }

  Future<void> cancelAll() => _plugin.cancelAll();
}
