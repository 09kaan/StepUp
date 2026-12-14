import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/widgets/error_message.dart';

import '../../models/challenge.dart';
import '../../models/challenge_template.dart';
import 'challenge_controller.dart';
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

String _num(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

class EditChallengesScreen extends ConsumerStatefulWidget {
  const EditChallengesScreen({super.key});

  @override
  ConsumerState<EditChallengesScreen> createState() =>
      _EditChallengesScreenState();
}

class _EditChallengesScreenState
    extends ConsumerState<EditChallengesScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(challengeTemplateRepoProvider).ensureDefaults(),
    );
  }

  Future<void> _edit(ChallengeTemplate? existing) async {
    final isNew = existing == null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final goalCtrl = TextEditingController(
        text: existing != null ? _num(existing.goalValue) : '');
    var unit = existing?.unit ?? ChallengeUnit.reps;
    var verification =
        existing?.verification ?? VerificationKind.manual;

    final okPressed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(isNew ? t('Yeni görev') : t('Görevi düzenle')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(labelText: t('Görev adı')),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: goalCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true),
                  decoration:
                      InputDecoration(labelText: t('Hedef değeri')),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<ChallengeUnit>(
                  value: unit,
                  decoration: InputDecoration(labelText: t('Birim')),
                  items: ChallengeUnit.values
                      .map((u) => DropdownMenuItem(
                          value: u, child: Text(_unitLabel(u))))
                      .toList(),
                  onChanged: (v) => setLocal(() => unit = v ?? unit),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<VerificationKind>(
                  value: verification,
                  decoration: InputDecoration(labelText: t('Onay türü')),
                  items: [
                    DropdownMenuItem(
                      value: VerificationKind.manual,
                      child: Text(t('Elle onay')),
                    ),
                    DropdownMenuItem(
                      value: VerificationKind.auto,
                      child: Text(t('Otomatik (km mesafe)')),
                    ),
                  ],
                  onChanged: (v) =>
                      setLocal(() => verification = v ?? verification),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Vazgeç')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('Kaydet')),
            ),
          ],
        ),
      ),
    );

    if (okPressed != true) return;

    final goal = double.tryParse(goalCtrl.text.replaceAll(',', '.')) ?? 0;
    if (titleCtrl.text.trim().isEmpty || goal <= 0) return;

    final tpl = existing ?? ChallengeTemplate();
    tpl.title = titleCtrl.text.trim();
    tpl.goalValue = goal;
    tpl.unit = unit;
    tpl.verification = verification;

    if (isNew) {
      tpl.sortOrder = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    }

    await ref.read(challengeTemplateRepoProvider).save(tpl);
    ref.invalidate(challengeSuggestionsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final asyncTemplates = ref.watch(challengeTemplatesProvider);
    final suggestions =
        ref.watch(challengeSuggestionsProvider).valueOrNull ?? const {};

    return Scaffold(
      appBar: AppBar(
        title: Text(t('Görevleri Düzenle')),
        actions: [
          IconButton(
            tooltip: t('Bugünü yenile'),
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              await ref.read(challengeRepoProvider).regenerateToday();
              ref.invalidate(todayChallengesProvider);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(t('Bugünkü görevler şablonlardan yenilendi.')),
                  ),
                );
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(null),
        icon: const Icon(Icons.add),
        label: Text(t('Görev ekle')),
      ),
      body: asyncTemplates.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorMessage(t('Görev listesi yüklenemedi. Geri dönüp yeniden dene.'), error: e),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Text(t('Henüz görev yok. Alttan ekle.')),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final tpl = list[i];
              final suggested = suggestions[tpl.id];

              return Dismissible(
                key: ValueKey(tpl.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (_) {
                  ref.read(challengeTemplateRepoProvider).delete(tpl.id);
                  ref.invalidate(challengeSuggestionsProvider);
                },
                child: Column(
                  children: [
                    ListTile(
                      leading: Switch(
                        value: tpl.enabled,
                        onChanged: (v) => ref
                            .read(challengeTemplateRepoProvider)
                            .setEnabled(tpl.id, v),
                      ),
                      title: Text(t(tpl.title)),
                      subtitle: Text(
                        '${_num(tpl.goalValue)} ${_unitLabel(tpl.unit)} • '
                        '${tpl.verification == VerificationKind.auto ? t('otomatik') : t('elle onay')}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _edit(tpl),
                      ),
                    ),
                    if (suggested != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Row(
                          children: [
                            const Icon(Icons.trending_up,
                                size: 18, color: Colors.teal),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                  t('Son 7 gün hep tamamladın — {n} {u} yapalım mı?', {'n': _num(suggested), 'u': _unitLabel(tpl.unit)})),
                            ),
                            TextButton(
                              onPressed: () async {
                                tpl.goalValue = suggested;
                                await ref
                                    .read(challengeTemplateRepoProvider)
                                    .save(tpl);
                                ref.invalidate(challengeSuggestionsProvider);
                              },
                              child: Text(t('Yükselt')),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
