import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/widgets/error_message.dart';

import '../../services/stats_repository.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/format.dart';
import '../../shared/widgets/step_bar_chart.dart';
import '../../theme/app_theme.dart';
import 'stats_controller.dart';
import '../../l10n/l10n.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  bool _weekly = true;

  @override
  Widget build(BuildContext context) {
    final async = _weekly
        ? ref.watch(weeklyStatsProvider)
        : ref.watch(monthlyStatsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(t('İstatistikler'))),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(weeklyStatsProvider);
          ref.invalidate(monthlyStatsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Center(
              child: SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: true, label: Text(t('Hafta'))),
                  ButtonSegment(value: false, label: Text(t('Ay'))),
                ],
                selected: {_weekly},
                onSelectionChanged: (s) => setState(() => _weekly = s.first),
              ),
            ),
            const SizedBox(height: 20),
            async.when(
              loading: () => const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator())),
              error: (e, _) => ErrorMessage(t('İstatistikler yüklenemedi. Aşağı çekerek yeniden dene.'), error: e, centered: false),
              data: (s) => Column(
                children: [
                  _SummaryGrid(summary: s),
                  const SizedBox(height: 20),
                  SectionHeader(
                      _weekly ? t('Son 7 gün') : t('Son 30 gün'),
                      trailing: t('adım')),
                  const SizedBox(height: 8),
                  AppCard(
                    child: SizedBox(
                      height: 200,
                      child: s.bestSteps == 0
                          ? Center(
                              child: Text(
                                t('Henüz veri yok.\nYürüdükçe grafiğin dolacak.'),
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                            )
                          : StepBarChart(
                              days: s.days,
                              weekdayLabels: _weekly,
                              height: 200,
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.circle, size: 10, color: AppColors.brand),
                      const SizedBox(width: 6),
                      Text(t('Hedefe ulaşılan gün'),
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                      const SizedBox(width: 16),
                      Icon(Icons.circle,
                          size: 10,
                          color: AppColors.brandSoft.withValues(alpha: 0.55)),
                      const SizedBox(width: 6),
                      Text(t('Diğer günler'),
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  final StatsSummary summary;
  const _SummaryGrid({required this.summary});

  @override
  Widget build(BuildContext context) {
    final items = [
      _S(t('Toplam adım'), formatSteps(summary.totalSteps), Icons.directions_walk),
      _S(t('Günlük ortalama'), formatSteps(summary.avgSteps), Icons.trending_up),
      _S(t('Toplam mesafe'), '${formatDecimal(summary.totalKm, 1)} km',
          Icons.straighten),
      _S(t('En iyi gün'), formatSteps(summary.bestSteps), Icons.emoji_events),
      _S(t('Çıkılan kat'), '${summary.totalFlights}', Icons.stairs),
      _S(t('Hedefe ulaşılan'), t('{a}/{b} gün', {'a': summary.goalDays, 'b': summary.days.length}),
          Icons.flag),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.7,
      children: items.map((d) => _StatTile(data: d)).toList(),
    );
  }
}

class _S {
  final String label;
  final String value;
  final IconData icon;
  _S(this.label, this.value, this.icon);
}

class _StatTile extends StatelessWidget {
  final _S data;
  const _StatTile({required this.data});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(data.icon, size: 20, color: AppColors.brand),
          const SizedBox(height: 8),
          Text(data.value,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(data.label,
              style:
                  TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}
