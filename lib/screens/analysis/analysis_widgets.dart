import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/activity_store.dart';
import '../../theme/app_colors.dart';
import 'analysis_data.dart';

// ───────── 도넛 그래프 (204 * 204) ─────────
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.counts,
    this.size = 204,
    this.stroke = 36,
  });

  final Map<ActivityCategory, int> counts;
  final double size; // 도넛 전체 크기
  final double stroke; // 도넛 두께

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DonutPainter(counts, total, stroke),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$total',
                style: const TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '활동',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.counts, this.total, this.stroke);
  final Map<ActivityCategory, int> counts;
  final int total;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    if (total == 0) {
      paint.color = const Color(0xFFF2F4F7);
      canvas.drawArc(rect, 0, math.pi * 2, false, paint);
      return;
    }

    var start = -math.pi / 2; // 12시 방향부터
    for (final c in categoryOrder) {
      final n = counts[c] ?? 0;
      if (n == 0) continue;
      final sweep = math.pi * 2 * n / total;
      paint.color = categoryColor(c);
      canvas.drawArc(rect, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.total != total || old.counts != counts;
}

// ───────── 월별 막대 그래프 ─────────
class MonthlyBarChart extends StatelessWidget {
  const MonthlyBarChart({
    super.key,
    required this.months,
    required this.values,
    required this.selectedIndex,
    this.onTap,
    this.maxBarHeight = 130,
  });

  final List<DateTime> months;
  final List<int> values;
  final int selectedIndex;
  final ValueChanged<int>? onTap;
  final double maxBarHeight;

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<int>(0, math.max);
    return SizedBox(
      height: maxBarHeight + 70,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < months.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap == null ? null : () => onTap!(i),
                child: _bar(i, maxV),
              ),
            ),
        ],
      ),
    );
  }

  Widget _bar(int i, int maxV) {
    final selected = i == selectedIndex;
    final v = values[i];
    final h = maxV == 0 ? 8.0 : math.max(8.0, maxBarHeight * v / maxV);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          '$v개',
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            color: selected ? const Color(0xFF038AFE) : const Color(0xFFADB1BA),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 40,
          height: h,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF038AFE) : const Color(0xFFE1E8F2),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '${months[i].month}월',
          style: TextStyle(
            fontSize: 16,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            color: selected ? AppColors.textDark : const Color(0xFFADB1BA),
          ),
        ),
      ],
    );
  }
}
