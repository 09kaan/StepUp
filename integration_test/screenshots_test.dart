// App Store ekran görüntüleri: uygulamanın gerçek ekranları, örnek verilerle.
// Codemagic'in `ios-screenshots` akışı bunu iPhone simülatöründe çalıştırır.
import 'dart:math' as math;

import 'package:fitwalk/app.dart';
import 'package:fitwalk/app_prefs.dart';
import 'package:fitwalk/features/dashboard/dashboard_controller.dart';
import 'package:fitwalk/l10n/l10n.dart';
import 'package:fitwalk/main.dart';
import 'package:fitwalk/models/app_settings.dart';
import 'package:fitwalk/models/challenge.dart';
import 'package:fitwalk/models/challenge_template.dart';
import 'package:fitwalk/models/daily_activity.dart';
import 'package:fitwalk/models/walk_session.dart';
import 'package:fitwalk/services/challenge_repository.dart';
import 'package:fitwalk/services/challenge_template_repository.dart';
import 'package:fitwalk/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

const _goal = 10000;

/// `--dart-define=SHOT_LANG=en` İngilizce ekranları çeker; dosya adları dil ön
/// ekiyle başlar (tr_01_bugun.png, en_01_bugun.png).
const _lang = String.fromEnvironment('SHOT_LANG', defaultValue: 'tr');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('App Store ekran görüntüleri', (tester) async {
    // Çizim hataları (taşma vb.) testi bitirmesin; günlüğe yazılsın ki
    // düzeltilebilsin. Sonda eski işleyici geri konur, yoksa test bozulur.
    final originalOnError = FlutterError.onError;
    // Uygulamanın print çıktısı flutter drive günlüğüne gelmez; hatalar
    // reportData ile sürücüye gönderilir, o da günlüğe yazar.
    final errors = <String>[];
    FlutterError.onError = (details) {
      errors.add('${details.exceptionAsString()}\n'
          'context: ${details.context}\n'
          '${'${details.stack}'.split('\n').take(10).join('\n')}');
    };
    NotificationService.disabled = true;
    await initializeDateFormatting('tr_TR', null);
    await initializeDateFormatting('en_US', null);

    final dir = await getApplicationDocumentsDirectory();
    final isar = await Isar.open(
      [
        DailyActivitySchema,
        WalkSessionSchema,
        ChallengeSchema,
        ChallengeTemplateSchema,
        AppSettingSchema,
      ],
      directory: dir.path,
      name: 'screenshots',
    );
    await isar.writeTxn(() => isar.clear());
    final today = await _seed(isar);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        isarProvider.overrideWithValue(isar),
        todayActivityProvider.overrideWith((ref) async => today),
        initialPrefsProvider.overrideWithValue(AppPrefs(
          language: _lang == 'en' ? AppLanguage.en : AppLanguage.tr,
          themeMode: ThemeMode.light,
          onboardingDone: true,
        )),
      ],
      child: const WalkApp(),
    ));

    Future<void> wait(int seconds) async {
      for (var i = 0; i < seconds * 4; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    Future<void> shot(String name) async {
      await wait(2);
      await binding.takeScreenshot('${_lang}_$name');
    }

    // pageBack() "Back" ipucunu arar; Türkçede ipucu "Geri" olduğundan geri
    // düğmesine türüyle dokunulur.
    Future<void> goBack() async {
      await tester.tap(find.byType(BackButton).last);
      await wait(2);
    }

    Future<void> openTab(String label) async {
      await tester.tap(find.descendant(
          of: find.byType(NavigationBar), matching: find.text(t(label))));
      await wait(3);
    }

    await wait(4);
    await shot('01_bugun');

    await tester.tap(find.text(t('Görevler')).first);
    await wait(3);
    await shot('05_gorevler');
    await goBack();

    await openTab('Geçmiş');
    await shot('03_gecmis');

    await tester.tap(find.text(t('Sabah Yürüyüşü')).first);
    await wait(8); // harita karoları yüklensin
    await shot('02_yuruyus_detay');

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await wait(2);
    await shot('04_yukseklik_bolumler');

    await goBack();

    await openTab('Profil');
    await shot('06_profil');

    await openTab('Yürüyüş');
    await wait(6);
    await shot('07_yuruyus_baslat');

    // Koyu tema
    final container = ProviderScope.containerOf(
        tester.element(find.byType(RootScreen)));
    await container.read(appPrefsProvider.notifier).setThemeMode(ThemeMode.dark);
    await openTab('Bugün');
    await wait(3);
    await shot('08_koyu_bugun');

    FlutterError.onError = originalOnError;
    (binding.reportData ??= <String, dynamic>{})['errors'] = errors;
  });
}

/// Örnek veriler: son 14 günün adımları, birkaç yürüyüş ve bugünün görevleri.
Future<DailyActivity> _seed(Isar isar) async {
  final now = DateTime.now();
  final day0 = DateTime(now.year, now.month, now.day);
  const steps = [7842, 11230, 10480, 12905, 10112, 13640, 10870, 11502,
      10215, 6120, 12044, 10988, 9230, 11760];

  final days = <DailyActivity>[];
  for (var i = 0; i < steps.length; i++) {
    final s = steps[i];
    days.add(DailyActivity.create(
      date: DateTime(day0.year, day0.month, day0.day - i),
      steps: s,
      distanceMeters: s * 0.76,
      activeCalories: s * 0.04,
      goalSteps: _goal,
      goalReached: s >= _goal,
      flightsClimbed: 3 + (s % 7),
    ));
  }

  final walks = <WalkSession>[
    _walk(DateTime(day0.year, day0.month, day0.day, 7, 40), 46, returnInland: true),
    _walk(DateTime(day0.year, day0.month, day0.day - 1, 18, 5), 38),
    _walk(DateTime(day0.year, day0.month, day0.day - 2, 7, 15), 52, returnInland: true),
    _walk(DateTime(day0.year, day0.month, day0.day - 4, 19, 10), 31),
    _walk(DateTime(day0.year, day0.month, day0.day - 6, 12, 30), 41, returnInland: true),
  ];

  await isar.writeTxn(() async {
    await isar.dailyActivitys.putAll(days);
    await isar.walkSessions.putAll(walks);
    await isar.appSettings.put(AppSetting()..dailyStepGoal = _goal);
  });

  await ChallengeTemplateRepository(isar).ensureDefaults();
  final repo = ChallengeRepository(isar);
  await repo.ensureTodayChallenges();
  final todays = await repo.todayChallenges();
  await isar.writeTxn(() async {
    for (final c in todays) {
      c.progress = c.unit == ChallengeUnit.km ? 3.1 : (c.title == 'Şınav' ? 10 : 6);
      c.isCompleted = c.progress >= c.goalValue;
      await isar.challenges.put(c);
    }
  });

  return days.first;
}

/// Bebek–Rumelihisarı sahilinde gidiş-dönüş bir rota.
WalkSession _walk(DateTime start, int minutes, {bool returnInland = false}) {
  const coast = [
    [41.0768, 29.0437], [41.0790, 29.0440], [41.0812, 29.0452],
    [41.0830, 29.0480], [41.0845, 29.0520], [41.0855, 29.0555],
    [41.0866, 29.0572],
  ];
  final path = <List<double>>[
    ...coast.map((p) => [p[0], p[1], 6.0]),
    ...coast.reversed.map((p) => returnInland
        ? [p[0] - 0.0004, p[1] - 0.0016, 32.0]
        : [p[0], p[1], 6.0]),
  ];

  final points = <RoutePoint>[];
  const perLeg = 18;
  final total = (path.length - 1) * perLeg;
  for (var leg = 0; leg < path.length - 1; leg++) {
    for (var k = 0; k < perLeg; k++) {
      final t = k / perLeg;
      final a = path[leg], b = path[leg + 1];
      final idx = leg * perLeg + k;
      final alt = a[2] + (b[2] - a[2]) * t + 3 * math.sin(idx / 9);
      points.add(RoutePoint.of(
        a[0] + (b[0] - a[0]) * t,
        a[1] + (b[1] - a[1]) * t,
        start.add(Duration(seconds: (minutes * 60 * idx / total).round())),
        alt,
        4,
        (minutes * 60 * idx / total).round(),
      ));
    }
  }

  var distance = 0.0, gain = 0.0, maxAlt = 0.0;
  for (var i = 1; i < points.length; i++) {
    final p = points[i - 1], q = points[i];
    distance += Geolocator.distanceBetween(p.lat, p.lng, q.lat, q.lng);
    if (q.altitude > p.altitude) gain += q.altitude - p.altitude;
    maxAlt = math.max(maxAlt, q.altitude);
  }

  return WalkSession()
    ..startTime = start
    ..endTime = start.add(Duration(minutes: minutes))
    ..distanceMeters = distance
    ..elevationGainMeters = gain
    ..maxAltitude = maxAlt
    ..avgGradePercent = returnInland ? 2.4 : 0.8
    ..climbingDistanceMeters = distance * 0.3
    ..movingDurationSeconds = minutes * 60
    ..isActive = false
    ..points = points;
}
