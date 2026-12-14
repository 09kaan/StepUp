import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../main.dart';
import '../../models/walk_session.dart';
import '../../services/notification_service.dart';
import '../../services/suggestion_service.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/error_message.dart';
import '../../shared/widgets/step_bar_chart.dart';
import '../../theme/app_theme.dart';
import '../challenges/challenge_controller.dart';
import '../challenges/challenges_screen.dart';
import '../settings/settings_screen.dart';
import '../settings/settings_widgets.dart';
import '../stats/stats_screen.dart';
import '../walk/walk_detail_screen.dart';
import '../walk/walk_tracking_controller.dart';
import 'dashboard_controller.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Ekran açıkken her 20 sn'de bir sağlık verisini tazele (canlı dolum).
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _refresh());
    unawaited(_askNotificationPermissionAfterHealth());
  }

  Future<void> _askNotificationPermissionAfterHealth() async {
    try {
      await ref.read(todayActivityProvider.future);
    } catch (_) {
      // Sağlık verisi gelmese de hatırlatma izni sorulabilir.
    }
    if (!mounted) return;
    final reminder = await ref.read(settingsRepoProvider).reminder();
    if (!reminder.enabled || !mounted) return;
    await NotificationService.instance.requestPermissions();
    if (!mounted) return;
    final isar = ref.read(isarProvider);
    await NotificationService.instance.syncReminderWithTodayActivity(isar);
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Uygulama arka plandan öne gelince anında tazele.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _refresh() {
    ref.invalidate(todayActivityProvider);
    ref.invalidate(streakProvider);
    ref.invalidate(goalSuggestionProvider);
    ref.invalidate(weekStepsProvider);
    ref.invalidate(todayChallengesProvider);
    final isar = ref.read(isarProvider);
    unawaited(NotificationService.instance.syncReminderWithTodayActivity(isar));
  }

  Future<void> _editGoal(int current) async {
    final v = await showGoalSheet(context, current);
    if (v != null) await saveStepGoal(ref, v);
  }

  @override
  Widget build(BuildContext context) {
    final activityAsync = ref.watch(todayActivityProvider);
    final streakAsync = ref.watch(streakProvider);

    return Scaffold(
      appBar: AppBar(title: Text(t('Bugün'))),
      body: RefreshIndicator(
        onRefresh: () async {
          _refresh();
          await ref.read(todayActivityProvider.future);
        },
        child: activityAsync.when(
          loading: () => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: const [
              SizedBox(height: 240),
              Center(child: CircularProgressIndicator()),
            ],
          ),
          error: (e, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const SizedBox(height: 160),
              ErrorMessage(
                t('Adım verine ulaşılamadı. iPhone Ayarlar > Sağlık > Veri '
                    "Erişimi bölümünden Yürüyelim'e izin verip aşağı çekerek "
                    'yenile.'),
                error: e,
              ),
            ],
          ),
          data: (a) {
            final steps = a.steps;
            final goal = a.goalSteps;
            final km = a.distanceMeters / 1000;
            final kcal = a.activeCalories;
            final goalReached = a.goalReached;
            final challenges = ref.watch(todayChallengesProvider).asData?.value;
            final week = ref.watch(weekStepsProvider).asData?.value;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Center(
                  child: _GoalRing(
                    steps: steps,
                    goal: goal,
                    onTap: () => _editGoal(goal),
                  ),
                ),
                Center(
                  child: TextButton.icon(
                    onPressed: () => _editGoal(goal),
                    icon: const Icon(Icons.edit, size: 16),
                    label: Text(t('Hedef: {n} adım', {'n': formatSteps(goal)})),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        icon: Icons.straighten,
                        value: '${formatDecimal(km, 2)} km',
                        label: t('Mesafe'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniStat(
                        icon: Icons.local_fire_department,
                        value: '${kcal.toStringAsFixed(0)} kcal',
                        label: t('Kalori'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniStat(
                        icon: Icons.flag,
                        value: challenges == null
                            ? '-'
                            : '${challenges.where((c) => c.isCompleted).length}/${challenges.length}',
                        label: t('Görevler'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const ChallengesScreen()),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ref.watch(goalSuggestionProvider).maybeWhen(
                      data: (sug) => sug == null
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _SuggestionCard(
                                suggestion: sug,
                                onAccept: () =>
                                    saveStepGoal(ref, sug.suggestedGoal),
                              ),
                            ),
                      orElse: () => const SizedBox.shrink(),
                    ),
                if (week != null)
                  AppCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const StatsScreen()),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(t('Bu hafta'),
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700)),
                            const Spacer(),
                            Text(
                              t('ort. {n}', {'n': formatSteps(week.avgSteps)}),
                              style: TextStyle(
                                  fontSize: 13, color: AppColors.textMuted),
                            ),
                            Icon(Icons.chevron_right,
                                color: AppColors.textMuted),
                          ],
                        ),
                        const SizedBox(height: 12),
                        StepBarChart(days: week.days, goal: goal, height: 120),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                streakAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (s) => _StreakCard(
                    current: s.current,
                    longest: s.longest,
                    freeze: s.freezeAvailable,
                    canProtect: s.freezeAvailable > 0 && !goalReached,
                    onProtect: () async {
                      await ref
                          .read(dailyActivityRepoProvider)
                          .setProtected(DateTime.now(), true);
                      ref.invalidate(streakProvider);
                    },
                  ),
                ),
                ref.watch(walkHistoryProvider).maybeWhen(
                      data: (walks) => walks.isEmpty
                          ? const SizedBox.shrink()
                          : _LastWalk(walk: walks.first),
                      orElse: () => const SizedBox.shrink(),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LastWalk extends StatelessWidget {
  final WalkSession walk;
  const _LastWalk({required this.walk});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(t('Son Yürüyüş'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        AppCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => WalkDetailScreen(session: walk)),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.brand.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.directions_walk,
                    color: AppColors.brandOnSurface),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(walk.displayTitle,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(
                      '${formatDecimal(walk.distanceMeters / 1000, 2)} km • '
                      '${formatDuration(walk.durationSeconds)} • '
                      '${formatDateTimeShort(walk.startTime)}',
                      style:
                          TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ],
    );
  }
}

class _GoalRing extends StatelessWidget {
  final int steps;
  final int goal;
  final VoidCallback onTap;
  const _GoalRing(
      {required this.steps, required this.goal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fraction = goal > 0 ? (steps / goal).clamp(0.0, 1.0) : 0.0;
    return Semantics(
      button: true,
      label: t('{s} / {g} adım. Hedefi değiştir',
          {'s': formatSteps(steps), 'g': formatSteps(goal)}),
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 240,
          height: 240,
          child: CustomPaint(
            painter: _RingPainter(fraction, AppColors.track),
            child: Center(
              child: ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(formatSteps(steps),
                        style: TextStyle(
                            fontSize: 52,
                            fontWeight: FontWeight.w800,
                            color: AppColors.brandOnSurface)),
                    Text(t('/ {n} adım', {'n': formatSteps(goal)}),
                        style: TextStyle(
                            fontSize: 16, color: AppColors.textMuted)),
                    const SizedBox(height: 6),
                    Text(formatPercent((fraction * 100).round()),
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double fraction;
  final Color track;
  _RingPainter(this.fraction, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.width / 2) - 12;
    const stroke = 18.0;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    final rect = Rect.fromCircle(center: center, radius: radius);
    final fg = Paint()
      ..shader = const SweepGradient(
        startAngle: -1.5708,
        endAngle: 4.7124,
        colors: [AppColors.brandSoft, AppColors.brand],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -1.5708, 6.2832 * fraction, false, fg);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction || old.track != track;
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final VoidCallback? onTap;

  const _MiniStat({
    required this.icon,
    required this.value,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      child: Column(
        children: [
          Icon(icon, size: 20, color: AppColors.brandOnSurface),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label,
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
              if (onTap != null)
                Icon(Icons.chevron_right,
                    size: 14, color: AppColors.textMuted),
            ],
          ),
        ],
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  final int current;
  final int longest;
  final int freeze;
  final bool canProtect;
  final VoidCallback onProtect;

  const _StreakCard({
    required this.current,
    required this.longest,
    required this.freeze,
    required this.canProtect,
    required this.onProtect,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StreakStat(
                  icon: Icons.local_fire_department,
                  value: '$current',
                  label: t('Güncel seri')),
              _StreakStat(
                  icon: Icons.emoji_events,
                  value: '$longest',
                  label: t('En uzun')),
              _StreakStat(
                  icon: Icons.ac_unit,
                  value: '$freeze',
                  label: t('Telafi hakkı')),
            ],
          ),
          if (canProtect) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: onProtect,
                icon: const Icon(Icons.ac_unit),
                label: Text(t('Bugünü telafi günü yap')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StreakStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StreakStat(
      {required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 26, color: AppColors.brandOnSurface),
        const SizedBox(height: 6),
        Text(value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
      ],
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  final GoalSuggestion suggestion;
  final Future<void> Function() onAccept;

  const _SuggestionCard({required this.suggestion, required this.onAccept});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.trending_up, color: AppColors.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(t('Hedefini yükseltmeye hazırsın'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            t('Son 7 gündür {a} adım hedefini rahatça tutturuyorsun. '
                '{b} adıma çıkaralım mı?', {
              'a': formatSteps(suggestion.currentGoal),
              'b': formatSteps(suggestion.suggestedGoal),
            }),
            style: TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onAccept,
              child: Text(t('{n} adıma çıkar',
                  {'n': formatSteps(suggestion.suggestedGoal)})),
            ),
          ),
        ],
      ),
    );
  }
}
