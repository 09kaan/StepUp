import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/widgets/error_message.dart';

import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/format.dart';
import '../../theme/app_theme.dart';
import 'records_controller.dart';
import '../../l10n/l10n.dart';

String _date(DateTime? d) => d == null ? '-' : formatDate(d);

class RecordsScreen extends ConsumerWidget {
  const RecordsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(recordsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t('Kişisel Rekorlar'))),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(recordsProvider),
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              ErrorMessage(t('Rekorlar yüklenemedi. Aşağı çekerek yeniden dene.'), error: e),
            ],
          ),
          data: (r) {
            final hasData =
                r.bestDaySteps > 0 || r.longestWalkKm > 0 || r.highestElevation > 0;
            if (!hasData) {
              return ListView(
                children: [
                  Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: Text(
                        t('Henüz rekor yok.\nYürüdükçe rekorların burada birikecek.'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  ),
                ],
              );
            }
            final items = <_Rec>[
              _Rec(Icons.local_fire_department, t('En uzun seri'),
                  t('{n} gün', {'n': r.longestStreak}), t('Üst üste hedef tutturma')),
              _Rec(Icons.directions_walk, t('En çok adım (gün)'),
                  formatSteps(r.bestDaySteps), _date(r.bestDayDate)),
              _Rec(Icons.route, t('En uzun yürüyüş'),
                  '${formatDecimal(r.longestWalkKm, 2)} km',
                  _date(r.longestWalkDate)),
              _Rec(Icons.timer, t('En uzun süre'), formatDuration(r.longestWalkSeconds),
                  _date(r.longestWalkDate)),
              if (r.highestElevation > 0)
                _Rec(Icons.terrain, t('En çok tırmanış'),
                    '${r.highestElevation.toStringAsFixed(0)} m',
                    _date(r.highestElevationDate)),
            ];
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                SectionHeader(t('Tüm zamanlar')),
                const SizedBox(height: 8),
                ...items.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _RecordCard(rec: e),
                  ),
                ),
                AppCard(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Mini(t('Toplam adım'), formatSteps(r.totalSteps)),
                      _Mini(t('Toplam mesafe'),
                          '${formatDecimal(r.totalKm, 1)} km'),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Rec {
  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  _Rec(this.icon, this.title, this.value, this.subtitle);
}

class _RecordCard extends StatelessWidget {
  final _Rec rec;
  const _RecordCard({required this.rec});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.brand.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(rec.icon, color: AppColors.brand),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rec.title,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(rec.subtitle,
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(rec.value,
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  final String label;
  final String value;
  const _Mini(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
      ],
    );
  }
}
