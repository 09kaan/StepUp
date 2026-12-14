import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/dashboard/dashboard_controller.dart';
import 'l10n/l10n.dart';
import 'services/settings_repository.dart';

/// Uygulamanın görünümünü belirleyen tercihler: dil, tema, tanıtım.
class AppPrefs {
  final AppLanguage language;
  final ThemeMode themeMode;
  final bool onboardingDone;

  const AppPrefs({
    this.language = AppLanguage.system,
    this.themeMode = ThemeMode.system,
    this.onboardingDone = false,
  });

  AppPrefs copyWith({
    AppLanguage? language,
    ThemeMode? themeMode,
    bool? onboardingDone,
  }) =>
      AppPrefs(
        language: language ?? this.language,
        themeMode: themeMode ?? this.themeMode,
        onboardingDone: onboardingDone ?? this.onboardingDone,
      );

  static Future<AppPrefs> load(SettingsRepository repo) async => AppPrefs(
        language: await repo.language(),
        themeMode: await repo.themeMode(),
        onboardingDone: await repo.onboardingDone(),
      );
}

/// Açılışta okunan tercihler; main() içinde override edilir.
final initialPrefsProvider = Provider<AppPrefs>((ref) => const AppPrefs());

final appPrefsProvider =
    StateNotifierProvider<AppPrefsController, AppPrefs>((ref) {
  return AppPrefsController(
    ref.watch(settingsRepoProvider),
    ref.watch(initialPrefsProvider),
  );
});

class AppPrefsController extends StateNotifier<AppPrefs> {
  final SettingsRepository _repo;

  AppPrefsController(this._repo, AppPrefs initial) : super(initial);

  Future<void> setLanguage(AppLanguage language) async {
    await _repo.setLanguage(language);
    state = state.copyWith(language: language);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _repo.setThemeMode(mode);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> finishOnboarding() async {
    await _repo.setOnboardingDone();
    state = state.copyWith(onboardingDone: true);
  }
}

/// Alt sekme çubuğunda seçili sekme. Dil ya da tema değişince ağaç yeniden
/// kurulsa da kullanıcı bulunduğu sekmede kalır.
final rootTabProvider = StateProvider<int>((ref) => 0);

class RootTab {
  static const today = 0;
  static const walk = 1;
  static const history = 2;
  static const profile = 3;
}
