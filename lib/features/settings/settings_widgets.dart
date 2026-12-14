import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../shared/format.dart';

export '../../shared/format.dart';
import '../../theme/app_theme.dart';

const goalPresets = [4000, 6000, 8000, 10000, 12000];

/// Günlük adım hedefini seçtirir: hazır değerler ve 500'lük artı/eksi.
class GoalPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const GoalPicker({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              tooltip: t('Azalt'),
              onPressed: value > 1000 ? () => onChanged(value - 500) : null,
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 150,
              child: Column(
                children: [
                  Text(
                    formatSteps(value),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 40, fontWeight: FontWeight.w800),
                  ),
                  Text(t('adım / gün'),
                      style: TextStyle(color: AppColors.textMuted)),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: t('Artır'),
              onPressed: value < 50000 ? () => onChanged(value + 500) : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final p in goalPresets)
              ChoiceChip(
                label: Text(formatSteps(p)),
                selected: p == value,
                onSelected: (_) => onChanged(p),
              ),
          ],
        ),
      ],
    );
  }
}

/// Hedef seçim sayfası; kaydedilirse yeni hedefi döndürür.
Future<int?> showGoalSheet(BuildContext context, int current) {
  var value = current;
  return showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(t('Günlük adım hedefi'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              GoalPicker(
                value: value,
                onChanged: (v) => setState(() => value = v),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(value),
                  child: Text(t('Kaydet')),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 24 saatlik saat seçici; seçilen anı gece yarısından dakika olarak verir.
Future<int?> pickReminderTime(BuildContext context, int minuteOfDay) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: minuteOfDay ~/ 60, minute: minuteOfDay % 60),
    helpText: t('Hatırlatma saati'),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );
  return picked == null ? null : picked.hour * 60 + picked.minute;
}
