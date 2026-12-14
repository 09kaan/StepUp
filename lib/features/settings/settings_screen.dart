import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app_prefs.dart';
import '../../l10n/l10n.dart';
import '../../main.dart';
import '../../services/notification_service.dart';
import '../../services/settings_repository.dart';
import '../../theme/app_theme.dart';
import '../dashboard/dashboard_controller.dart';
import 'settings_widgets.dart';

final reminderSettingsProvider = FutureProvider<ReminderSettings>(
  (ref) => ref.watch(settingsRepoProvider).reminder(),
);

final stepGoalProvider = FutureProvider<int>(
  (ref) => ref.watch(settingsRepoProvider).stepGoal(),
);

/// Hedefi kaydeder ve ona bağlı ekranları tazeler.
Future<void> saveStepGoal(WidgetRef ref, int goal) async {
  await ref.read(settingsRepoProvider).setStepGoal(goal);
  ref.invalidate(stepGoalProvider);
  ref.invalidate(todayActivityProvider);
  ref.invalidate(goalSuggestionProvider);
  ref.invalidate(streakProvider);
  ref.invalidate(weekStepsProvider);
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _setReminder(WidgetRef ref,
      {bool? enabled, int? minuteOfDay}) async {
    await ref
        .read(settingsRepoProvider)
        .setReminder(enabled: enabled, minuteOfDay: minuteOfDay);
    ref.invalidate(reminderSettingsProvider);
    if (enabled == true) {
      await NotificationService.instance.requestPermissions();
    }
    await NotificationService.instance
        .syncReminderWithTodayActivity(ref.read(isarProvider));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPrefsProvider);
    final goal = ref.watch(stepGoalProvider).asData?.value;
    final reminder = ref.watch(reminderSettingsProvider).asData?.value;

    return Scaffold(
      appBar: AppBar(title: Text(t('Ayarlar'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _Section(t('Hedef')),
          Card(
            child: ListTile(
              leading: const Icon(Icons.flag),
              title: Text(t('Günlük adım hedefi')),
              trailing: Text(
                goal == null ? '' : formatSteps(goal),
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700),
              ),
              onTap: goal == null
                  ? null
                  : () async {
                      final v = await showGoalSheet(context, goal);
                      if (v != null) await saveStepGoal(ref, v);
                    },
            ),
          ),
          _Section(t('Hatırlatma')),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active),
                  title: Text(t('Günlük hatırlatma')),
                  subtitle: Text(t(
                      'Hedefini tutturmadığın ve yürümediğin günlerde bir kez')),
                  value: reminder?.enabled ?? true,
                  onChanged: reminder == null
                      ? null
                      : (v) => _setReminder(ref, enabled: v),
                ),
                ListTile(
                  leading: const Icon(Icons.schedule),
                  enabled: reminder?.enabled ?? false,
                  title: Text(t('Saat')),
                  trailing: Text(
                    reminder == null ? '' : formatClock(reminder.minuteOfDay),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  onTap: reminder == null
                      ? null
                      : () async {
                          final m = await pickReminderTime(
                              context, reminder.minuteOfDay);
                          if (m != null) {
                            await _setReminder(ref, minuteOfDay: m);
                          }
                        },
                ),
              ],
            ),
          ),
          _Section(t('Görünüm')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SegmentedButton<ThemeMode>(
                segments: [
                  ButtonSegment(
                      value: ThemeMode.system,
                      icon: const Icon(Icons.brightness_auto),
                      label: Text(t('Sistem'))),
                  ButtonSegment(
                      value: ThemeMode.light,
                      icon: const Icon(Icons.light_mode),
                      label: Text(t('Açık'))),
                  ButtonSegment(
                      value: ThemeMode.dark,
                      icon: const Icon(Icons.dark_mode),
                      label: Text(t('Koyu'))),
                ],
                selected: {prefs.themeMode},
                onSelectionChanged: (s) =>
                    ref.read(appPrefsProvider.notifier).setThemeMode(s.first),
              ),
            ),
          ),
          _Section(t('Dil')),
          Card(
            child: Column(
              children: [
                for (final (lang, label) in [
                  (AppLanguage.system, t('Telefonun dili')),
                  (AppLanguage.tr, 'Türkçe'),
                  (AppLanguage.en, 'English'),
                ])
                  ListTile(
                    title: Text(label),
                    trailing: prefs.language == lang
                        ? Icon(Icons.check, color: AppColors.brandOnSurface)
                        : null,
                    onTap: () => ref
                        .read(appPrefsProvider.notifier)
                        .setLanguage(lang),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  const _Section(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}
