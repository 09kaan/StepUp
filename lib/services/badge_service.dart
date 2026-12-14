import 'package:flutter/material.dart';
import 'profile_repository.dart';
import 'streak_service.dart';
import '../l10n/l10n.dart';

class AppBadge {
  final IconData icon;
  final String title;
  final String description;
  final bool earned;

  const AppBadge({
    required this.icon,
    required this.title,
    required this.description,
    required this.earned,
  });
}

class BadgeService {
  List<AppBadge> evaluate(ProfileStats s, StreakInfo streak) {
    return [
      AppBadge(
        icon: Icons.flag,
        title: t('İlk Adım'),
        description: t('İlk yürüyüşünü tamamla'),
        earned: s.walkCount >= 1,
      ),
      AppBadge(
        icon: Icons.directions_walk,
        title: t('10 km Kulübü'),
        description: t('Toplam 10 km yürü'),
        earned: s.totalWalkKm >= 10,
      ),
      AppBadge(
        icon: Icons.directions_run,
        title: t('50 km Kulübü'),
        description: t('Toplam 50 km yürü'),
        earned: s.totalWalkKm >= 50,
      ),
      AppBadge(
        icon: Icons.military_tech,
        title: t('100 km Kulübü'),
        description: t('Toplam 100 km yürü'),
        earned: s.totalWalkKm >= 100,
      ),
      AppBadge(
        icon: Icons.local_fire_department,
        title: t('7 Gün Seri'),
        description: t('7 günlük seri yakala'),
        earned: streak.longest >= 7,
      ),
      AppBadge(
        icon: Icons.fitness_center,
        title: t('30 Gün Seri'),
        description: t('30 günlük seri yakala'),
        earned: streak.longest >= 30,
      ),
      AppBadge(
        icon: Icons.terrain,
        title: t('Tırmanışçı'),
        description: t('Toplam 500 m tırmanış'),
        earned: s.totalElevationMeters >= 500,
      ),
      AppBadge(
        icon: Icons.check_circle,
        title: t('Görev Avcısı'),
        description: t('50 görev tamamla'),
        earned: s.completedChallenges >= 50,
      ),
    ];
  }
}
