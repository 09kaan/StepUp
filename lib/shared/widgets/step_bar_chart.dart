import 'package:flutter/material.dart';

import '../../services/stats_repository.dart';
import '../../theme/app_theme.dart';
import '../format.dart';

/// Günlük adım çubukları. Hedefe ulaşılan gün koyu, diğerleri açık renkte;
/// [goal] verilirse hedef kesikli çizgiyle gösterilir.
class StepBarChart extends StatelessWidget {
  final List<DayStat> days;
  final int? goal;
  final bool weekdayLabels;
  final double height;

  const StepBarChart({
    super.key,
    required this.days,
    this.goal,
    this.weekdayLabels = true,
    this.height = 160,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _Painter(
          days: days,
          goal: goal,
          weekdayLabels: weekdayLabels,
          muted: AppColors.textMuted,
          soft: AppColors.brandSoft.withValues(alpha: AppColors.dark ? 0.4 : 0.5),
          strong: AppColors.dark ? AppColors.brandSoft : AppColors.brand,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  final List<DayStat> days;
  final int? goal;
  final bool weekdayLabels;
  final Color muted;
  final Color soft;
  final Color strong;

  _Painter({
    required this.days,
    required this.goal,
    required this.weekdayLabels,
    required this.muted,
    required this.soft,
    required this.strong,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    const labelHeight = 18.0;
    final chartHeight = size.height - labelHeight;
    final n = days.length;
    final slot = size.width / n;
    final barWidth = (slot * (weekdayLabels ? 0.5 : 0.7)).clamp(2.0, 28.0);
    final maxSteps = days.fold<int>(0, (m, d) => d.steps > m ? d.steps : m);
    final top = [maxSteps, goal ?? 0].reduce((a, b) => a > b ? a : b);
    final maxVal = top <= 0 ? 1 : top;

    final tp = TextPainter(textDirection: TextDirection.ltr);

    for (var i = 0; i < n; i++) {
      final d = days[i];
      final h = (d.steps / maxVal) * (chartHeight - 6);
      final cx = slot * i + slot / 2;
      final rect = Rect.fromLTWH(
          cx - barWidth / 2, chartHeight - h, barWidth, h < 0 ? 0 : h);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        Paint()..color = d.goalReached ? strong : soft,
      );

      String? label;
      if (weekdayLabels) {
        label = formatWeekdayShort(d.day);
      } else if (i == 0 || i == n - 1 || d.day.day == 1 || i % 5 == 0) {
        label = '${d.day.day}';
      }
      if (label != null) {
        final isLast = i == n - 1;
        tp.text = TextSpan(
          text: label,
          style: TextStyle(
            fontSize: 10,
            color: isLast ? strong : muted,
            fontWeight: isLast ? FontWeight.w700 : FontWeight.w400,
          ),
        );
        tp.layout();
        tp.paint(
            canvas, Offset(cx - tp.width / 2, size.height - labelHeight + 4));
      }
    }

    final g = goal;
    if (g != null && g > 0) {
      final y = chartHeight - (g / maxVal) * (chartHeight - 6);
      final paint = Paint()
        ..color = muted.withValues(alpha: 0.6)
        ..strokeWidth = 1;
      for (double x = 0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.days != days ||
      old.goal != goal ||
      old.strong != strong ||
      old.muted != muted;
}
