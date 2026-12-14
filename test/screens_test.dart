import 'package:fitwalk/app_prefs.dart';
import 'package:fitwalk/features/dashboard/dashboard_controller.dart';
import 'package:fitwalk/l10n/l10n.dart';
import 'package:fitwalk/models/app_settings.dart';
import 'package:fitwalk/services/settings_repository.dart';
import 'package:fitwalk/features/onboarding/onboarding_screen.dart';
import 'package:fitwalk/features/settings/settings_screen.dart';
import 'package:fitwalk/shared/widgets/app_card.dart';
import 'package:fitwalk/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Isar'sız ayar deposu; yalnız bu ekranların kullandığı yöntemler.
class _MemorySettings implements SettingsRepository {
  int goal = 6000;
  bool reminderOn = true;
  int reminderMinute = ReminderSettings.defaultMinuteOfDay;
  bool onboarding = false;
  AppLanguage lang = AppLanguage.system;
  ThemeMode theme = ThemeMode.system;

  @override
  Future<int> stepGoal() async => goal;
  @override
  Future<void> setStepGoal(int g) async => goal = g;
  @override
  Future<ReminderSettings> reminder() async =>
      ReminderSettings(enabled: reminderOn, minuteOfDay: reminderMinute);
  @override
  Future<void> setReminder({bool? enabled, int? minuteOfDay}) async {
    reminderOn = enabled ?? reminderOn;
    reminderMinute = minuteOfDay ?? reminderMinute;
  }

  @override
  Future<bool> onboardingDone() async => onboarding;
  @override
  Future<void> setOnboardingDone() async => onboarding = true;
  @override
  Future<AppLanguage> language() async => lang;
  @override
  Future<void> setLanguage(AppLanguage l) async => lang = l;
  @override
  Future<ThemeMode> themeMode() async => theme;
  @override
  Future<void> setThemeMode(ThemeMode m) async => theme = m;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Tek ekranı uygulamanın teması ve diliyle açar; tanıtım bitince Bugün
/// ekranına (Isar ve Sağlık ister) geçilmez.
Widget _app(_MemorySettings repo, AppPrefs prefs, Widget home) {
  return ProviderScope(
    overrides: [
      settingsRepoProvider.overrideWithValue(repo),
      initialPrefsProvider.overrideWithValue(prefs),
    ],
    child: Consumer(builder: (context, ref, _) {
      final p = ref.watch(appPrefsProvider);
      L10n.apply(p.language, const Locale('tr'));
      return MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: p.themeMode,
        builder: (context, child) {
          AppColors.apply(Theme.of(context).brightness);
          return child!;
        },
        home: home,
      );
    }),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR', null);
    await initializeDateFormatting('en_US', null);
  });

  for (final lang in [AppLanguage.tr, AppLanguage.en]) {
    for (final theme in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('tanıtım ekranları taşmadan açılır ($lang, $theme)',
          (tester) async {
        await tester.binding.setSurfaceSize(const Size(375, 667));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final repo = _MemorySettings();
        await tester.pumpWidget(_app(repo,
            AppPrefs(language: lang, themeMode: theme), const OnboardingScreen()));
        await tester.pumpAndSettle();

        expect(
            find.text(lang == AppLanguage.en
                ? 'Welcome to Strideday'
                : "Yürüyelim'e hoş geldin"),
            findsOneWidget);

        for (var i = 0; i < 3; i++) {
          await tester.tap(find.byType(FilledButton));
          await tester.pumpAndSettle();
        }
        // Hedef sayfasında seçilen değer, son sayfada Başla ile kaydedilir.
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(repo.onboarding, isTrue);
      });
    }
  }

  testWidgets('tanıtımda seçilen hedef kaydedilir', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _MemorySettings();
    await tester.pumpWidget(_app(repo, const AppPrefs(language: AppLanguage.tr),
        const OnboardingScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton)); // İleri → hedef sayfası
    await tester.pumpAndSettle();
    await tester.tap(find.text('10.000'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Artır'));
    await tester.pumpAndSettle();
    expect(find.text('10.500'), findsOneWidget);
    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(repo.goal, 10500);
  });

  for (final lang in [AppLanguage.tr, AppLanguage.en]) {
    testWidgets('ayarlar ekranı ve dil değişimi ($lang)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(375, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = _MemorySettings()..lang = lang;
      await tester.pumpWidget(
          _app(repo, AppPrefs(language: lang), const SettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text(lang == AppLanguage.en ? 'Settings' : 'Ayarlar'),
          findsOneWidget);
      expect(find.text('19:00'), findsOneWidget);
      expect(find.text('6.000').evaluate().isNotEmpty ||
          find.text('6,000').evaluate().isNotEmpty, isTrue);

      await tester.tap(find.text(lang == AppLanguage.en ? 'Dark' : 'Koyu'));
      await tester.pumpAndSettle();
      expect(repo.theme, ThemeMode.dark);

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(repo.lang, AppLanguage.en);
      expect(find.text('Settings'), findsOneWidget);
    });
  }

  testWidgets('AppCard içindeki satırın dokunma dalgası görünür', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AppCard(
          onTap: () => tapped++,
          child: ListTile(title: const Text('Ayarlar'), onTap: () => tapped++),
        ),
      ),
    ));
    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();
    // Renkli kutu ListTile'ın üstünde olsaydı Flutter burada uyarı fırlatırdı.
    expect(tester.takeException(), isNull);
    expect(tapped, 1);
  });

  test('AppSetting yeni alanları boşken varsayılanlar kullanılır', () {
    final s = AppSetting();
    expect(s.reminderEnabled, isNull);
    expect(s.reminderMinuteOfDay, isNull);
    expect(s.language, isNull);
  });
}
