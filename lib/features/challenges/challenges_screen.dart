import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/widgets/error_message.dart';

import '../../models/challenge.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/section_header.dart';
import '../../theme/app_theme.dart';
import 'challenge_controller.dart';
import 'edit_challenges_screen.dart';
import '../../l10n/l10n.dart';

String _unitLabel(ChallengeUnit u) {
  switch (u) {
    case ChallengeUnit.reps:
      return t('tekrar');
    case ChallengeUnit.steps:
      return t('adım');
    case ChallengeUnit.km:
      return 'km';
    case ChallengeUnit.minutes:
      return t('dk');
  }
}

IconData _iconFor(Challenge c) {
  if (c.unit == ChallengeUnit.km || c.unit == ChallengeUnit.steps) {
    return Icons.directions_walk;
  }
  return Icons.fitness_center;
}

class ChallengesScreen extends ConsumerWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncList = ref.watch(todayChallengesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(t('Günlük Görevler')),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: t('Görevleri düzenle'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const EditChallengesScreen()),
            ),
          ),
        ],
      ),
      body: asyncList.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorMessage(t('Görevler yüklenemedi. Uygulamayı kapatıp yeniden aç.'), error: e),
        data: (list) {
          final done = list.where((c) => c.isCompleted).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              SectionHeader(t('Bugün'), trailing: t('{a} / {b} tamam', {'a': done, 'b': list.length})),
              const SizedBox(height: 4),
              ...list.map((c) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ChallengeTile(challenge: c),
                  )),
            ],
          );
        },
      ),
    );
  }
}

class _ChallengeTile extends ConsumerWidget {
  final Challenge challenge;
  const _ChallengeTile({required this.challenge});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = challenge;
    final unit = _unitLabel(c.unit);
    final manual = c.verification == VerificationKind.manual;

    return AppCard(
      onTap: manual
          ? () async {
              await ref
                  .read(challengeRepoProvider)
                  .setManualComplete(c.id, !c.isCompleted);
              ref.invalidate(todayChallengesProvider);
            }
          : null,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.brand
                  .withValues(alpha: c.isCompleted ? 0.18 : 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              c.isCompleted ? Icons.check_rounded : _iconFor(c),
              color: AppColors.brand,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t(c.title),
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 4),
                if (manual)
                  Text('${c.goalValue.toStringAsFixed(0)} $unit • ${t('elle onay')}',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.textMuted))
                else ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: c.progressFraction,
                      minHeight: 8,
                      backgroundColor: AppColors.track,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                      '${c.progress.toStringAsFixed(1)}/${c.goalValue.toStringAsFixed(0)} $unit',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textMuted)),
                ],
              ],
            ),
          ),
          if (manual)
            Icon(
              c.isCompleted
                  ? Icons.check_circle
                  : Icons.radio_button_unchecked,
              color: c.isCompleted ? AppColors.brandOnSurface : AppColors.faint,
            ),
        ],
      ),
    );
  }
}
