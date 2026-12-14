import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../main.dart'; // isarProvider
import '../../models/daily_activity.dart';
import '../../services/daily_activity_repository.dart';
import '../../services/health_service.dart';
import '../../services/settings_repository.dart';
import '../../services/stats_repository.dart';
import '../../services/streak_service.dart';
import '../../services/suggestion_service.dart';
import '../../services/home_widget_service.dart';

final healthServiceProvider = Provider<HealthService>((ref) => HealthService());

final dailyActivityRepoProvider = Provider<DailyActivityRepository>(
  (ref) => DailyActivityRepository(ref.watch(isarProvider)),
);

final streakServiceProvider = Provider<StreakService>(
  (ref) => StreakService(),
);

final settingsRepoProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(isarProvider));
});

final todayActivityProvider =
    FutureProvider<DailyActivity>((ref) async {
  final health = ref.watch(healthServiceProvider);
  final granted = await health.requestPermission();

  if (!granted) {
    throw Exception('Health permission not granted');
  }

  final summary = await health.getTodaySummary();
  final repo = ref.watch(dailyActivityRepoProvider);
  final goal = await ref.watch(settingsRepoProvider).stepGoal();

  final activity = await repo.upsertToday(summary, goalSteps: goal);
  await HomeWidgetService.update(steps: activity.steps, goal: activity.goalSteps);
  return activity;
});

final goalSuggestionProvider =
    FutureProvider<GoalSuggestion?>((ref) async {
  final today = await ref.watch(todayActivityProvider.future);
  final repo = ref.watch(dailyActivityRepoProvider);
  final recent = await repo.recentDays(7);
  return const SuggestionService()
      .suggestStepGoal(recent, today.goalSteps);
});

final streakProvider = FutureProvider<StreakInfo>((ref) async {
  await ref.watch(todayActivityProvider.future);
  final repo = ref.watch(dailyActivityRepoProvider);
  final days = await repo.recentDays(365);
  return ref.watch(streakServiceProvider).compute(days);
});

/// Bugün dahil son 7 gün; bugünün kaydı Sağlık'tan güncellendikten sonra okunur.
final weekStepsProvider = FutureProvider<StatsSummary>((ref) async {
  try {
    await ref.watch(todayActivityProvider.future);
  } catch (_) {
    // Sağlık verisi gelmese de kayıtlı günler gösterilir.
  }
  return StatsRepository(ref.watch(isarProvider)).summary(7);
});
