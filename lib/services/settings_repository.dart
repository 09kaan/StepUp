import 'package:flutter/material.dart' show ThemeMode;
import 'package:isar/isar.dart';

import '../l10n/l10n.dart';
import '../models/app_settings.dart';

class ReminderSettings {
  final bool enabled;
  final int minuteOfDay;

  const ReminderSettings({required this.enabled, required this.minuteOfDay});

  int get hour => minuteOfDay ~/ 60;
  int get minute => minuteOfDay % 60;

  static const defaultMinuteOfDay = 19 * 60;
}

class SettingsRepository {
  final Isar isar;

  SettingsRepository(this.isar);

  Future<AppSetting> load() async =>
      await isar.appSettings.get(0) ?? AppSetting();

  Future<void> _update(void Function(AppSetting s) change) async {
    await isar.writeTxn(() async {
      final s = await isar.appSettings.get(0) ?? AppSetting();
      change(s);
      await isar.appSettings.put(s);
    });
  }

  Future<int> stepGoal() async => (await load()).dailyStepGoal;

  Future<void> setStepGoal(int goal) => _update((s) => s.dailyStepGoal = goal);

  Future<AppLanguage> language() async =>
      appLanguageFromCode((await load()).language);

  Future<void> setLanguage(AppLanguage language) => _update((s) {
        s.language = switch (language) {
          AppLanguage.tr => 'tr',
          AppLanguage.en => 'en',
          AppLanguage.system => null,
        };
      });

  Future<ThemeMode> themeMode() async => switch ((await load()).themeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  Future<void> setThemeMode(ThemeMode mode) => _update((s) {
        s.themeMode = switch (mode) {
          ThemeMode.light => 'light',
          ThemeMode.dark => 'dark',
          ThemeMode.system => null,
        };
      });

  Future<ReminderSettings> reminder() async {
    final s = await load();
    return ReminderSettings(
      enabled: s.reminderEnabled ?? true,
      minuteOfDay: s.reminderMinuteOfDay ?? ReminderSettings.defaultMinuteOfDay,
    );
  }

  Future<void> setReminder({bool? enabled, int? minuteOfDay}) => _update((s) {
        if (enabled != null) s.reminderEnabled = enabled;
        if (minuteOfDay != null) s.reminderMinuteOfDay = minuteOfDay;
      });

  Future<bool> onboardingDone() async => (await load()).onboardingDone ?? false;

  Future<void> setOnboardingDone() => _update((s) => s.onboardingDone = true);
}
