import 'package:flutter/material.dart';

import '../../core/activity_store.dart';
import '../../theme/app_colors.dart';
import '../home/home_widgets.dart';
import 'analysis_data.dart';
import 'analysis_widgets.dart';

/// "최근 6개월 활동 변화" → 더 보기
class ActivityTrendScreen extends StatefulWidget {
  const ActivityTrendScreen({super.key, required this.month});
  final DateTime month;

  @override
  State<ActivityTrendScreen> createState() => _ActivityTrendScreenState();
}

class _ActivityTrendScreenState extends State<ActivityTrendScreen> {
  late DateTime _month = widget.month;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 22),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          '활동 변화',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w500,
            color: AppColors.textDark,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: activityStore,
        builder: (context, _) {
          final list = activitiesIn(_month);
          final counts = countByCategory(list);
          final months = lastSixMonths(_month);
          final values = [for (final m in months) activitiesIn(m).length];

          return ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${monthTitle(_month)} 활동',
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '총 ${list.length}개',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      '월별 활동 기록',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 28),
                    MonthlyBarChart(
                      months: months,
                      values: values,
                      selectedIndex: months.length - 1,
                      onTap: (i) => setState(() => _month = months[i]),
                    ),
                    const SizedBox(height: 20),
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 28),
                    _stackedBar(counts, list.length),
                    const SizedBox(height: 16),
                    for (final c in categoryOrder) _legendRow(c, counts[c] ?? 0),
                  ],
                ),
              ),
              Container(
                height: 8,
                margin: const EdgeInsets.symmetric(vertical: 24),
                color: const Color(0xFFF5F6F8),
              ),
              _recordHeader(),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      '이 달에 기록한 활동이 없어요',
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                )
              else
                for (final a in list) _recordTile(a),
            ],
          );
        },
      ),
    );
  }

  Widget _stackedBar(Map<ActivityCategory, int> counts, int total) {
    if (total == 0) {
      return Container(
        height: 8,
        decoration: BoxDecoration(
          color: const Color(0xFFF2F4F7),
          borderRadius: BorderRadius.circular(4),
        ),
      );
    }
    final shown = [for (final c in categoryOrder) if ((counts[c] ?? 0) > 0) c];
    return Row(
      children: [
        for (var i = 0; i < shown.length; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            flex: counts[shown[i]]!,
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: categoryColor(shown[i]),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _legendRow(ActivityCategory c, int n) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: categoryColor(c),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 14),
          Text(
            c.label,
            style: const TextStyle(fontSize: 17, color: AppColors.textDark),
          ),
          const Spacer(),
          Text(
            '$n개',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _recordHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
      child: Row(
        children: [
          const Text(
            '활동 기록',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: () {}, // TODO: 활동 탭으로 이동
            child: const Text(
              '모두 보기',
              style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recordTile(Activity a) {
    final d = activityDate(a);
    return GestureDetector(
      onTap: () {}, // TODO: ACTIVITY-05 상세
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
        child: Row(
          children: [
            Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.fieldBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: AssetOrIcon(
                a.category.iconAsset,
                a.category.fallbackIcon,
                size: 40,
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.category.label,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    a.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 26),
              child: Text(
                '${twoDigits(d.month)}.${twoDigits(d.day)}',
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.placeholder,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
