import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../services/badge_service.dart';
import '../../shared/format.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/error_message.dart';
import '../../shared/widgets/section_header.dart';
import '../../theme/app_theme.dart';
import '../challenges/challenges_screen.dart';
import '../dashboard/dashboard_controller.dart'; // streakProvider
import '../records/records_screen.dart';
import '../settings/settings_screen.dart';
import '../stats/stats_screen.dart';
import 'profile_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _open(BuildContext context, Widget screen) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(profileStatsProvider);
    final streakAsync = ref.watch(streakProvider);
    final badgesAsync = ref.watch(badgesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(t('Profil')),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: t('Ayarlar'),
            onPressed: () => _open(context, const SettingsScreen()),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(profileStatsProvider);
          ref.invalidate(badgesProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            statsAsync.when(
              loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator())),
              error: (e, _) => ErrorMessage(
                  t('İstatistikler yüklenemedi. Aşağı çekerek yeniden dene.'),
                  error: e,
                  centered: false),
              data: (s) {
                final streak = streakAsync.asData?.value;
                final items = [
                  _StatData(t('Toplam mesafe'),
                      '${formatDecimal(s.totalWalkKm, 1)} km', Icons.straighten),
                  _StatData(t('Yürüyüş sayısı'), '${s.walkCount}',
                      Icons.directions_walk),
                  _StatData(t('Toplam tırmanış'),
                      '${s.totalElevationMeters.toStringAsFixed(0)} m',
                      Icons.terrain),
                  _StatData(t('En uzun seri'),
                      t('{n} gün', {'n': streak?.longest ?? 0}),
                      Icons.local_fire_department),
                ];

                return GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 1.7,
                  children: items.map((d) => _StatTile(data: d)).toList(),
                );
              },
            ),
            const SizedBox(height: 20),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _LinkTile(
                    icon: Icons.flag,
                    title: t('Günlük Görevler'),
                    onTap: () => _open(context, const ChallengesScreen()),
                  ),
                  _LinkTile(
                    icon: Icons.bar_chart,
                    title: t('İstatistikler'),
                    onTap: () => _open(context, const StatsScreen()),
                  ),
                  _LinkTile(
                    icon: Icons.emoji_events,
                    title: t('Kişisel Rekorlar'),
                    onTap: () => _open(context, const RecordsScreen()),
                  ),
                  _LinkTile(
                    icon: Icons.settings,
                    title: t('Ayarlar'),
                    subtitle: t('Hedef, hatırlatma, tema, dil'),
                    onTap: () => _open(context, const SettingsScreen()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(t('Rozetler')),
            const SizedBox(height: 12),
            badgesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => ErrorMessage(
                  t('Rozetler yüklenemedi. Aşağı çekerek yeniden dene.'),
                  error: e,
                  centered: false),
              data: (badges) => GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 8,
                childAspectRatio: 0.74,
                children: badges.map((b) => _BadgeTile(badge: b)).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _LinkTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.brandOnSurface),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, style: TextStyle(color: AppColors.textMuted)),
      trailing: Icon(Icons.chevron_right, color: AppColors.textMuted),
      onTap: onTap,
    );
  }
}

class _StatData {
  final String label;
  final String value;
  final IconData icon;

  _StatData(this.label, this.value, this.icon);
}

class _StatTile extends StatelessWidget {
  final _StatData data;
  const _StatTile({required this.data});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(data.icon, size: 20, color: AppColors.brandOnSurface),
          const SizedBox(height: 8),
          Text(data.value,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(data.label,
              style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final AppBadge badge;
  const _BadgeTile({required this.badge});

  @override
  Widget build(BuildContext context) {
    final earned = badge.earned;

    return Tooltip(
      message: '${badge.title}\n${badge.description}',
      triggerMode: TooltipTriggerMode.tap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: earned
                  ? AppColors.brand.withValues(alpha: 0.14)
                  : AppColors.track,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                badge.icon,
                size: 26,
                color: earned ? AppColors.brandOnSurface : AppColors.faint,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            badge.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: earned ? FontWeight.w600 : FontWeight.w400,
              color: earned ? AppColors.text : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
