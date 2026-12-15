import 'package:flutter/material.dart';

import '../../core/schedule_store.dart';
import '../../theme/app_colors.dart';
import 'home_data.dart' show homeDir;
import 'home_widgets.dart';

/// 홈 "다가오는 일정" 카드 (HOME-06) - 누르면 달력
class NextScheduleCard extends StatefulWidget {
  const NextScheduleCard({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  State<NextScheduleCard> createState() => _NextScheduleCardState();
}

class _NextScheduleCardState extends State<NextScheduleCard> {
  @override
  void initState() {
    super.initState();
    scheduleStore.load(); // 계정이 바뀌었으면 다시 불러옴
  }

  String _dDay(Schedule s) {
    final d = dateOnly(s.start).difference(dateOnly(DateTime.now())).inDays;
    return d <= 0 ? 'D-Day' : 'D-$d';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: scheduleStore,
      builder: (context, _) {
        final next = scheduleStore.next;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GestureDetector(
            onTap: widget.onTap,
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const AssetOrIcon(
                    '$homeDir/icon_calendar.png',
                    Icons.event_available_rounded,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      next?.title ?? '다가오는 일정을 추가해보세요',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        color: next != null
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                  if (next != null)
                    Text(
                      _dDay(next),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    )
                  else
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.placeholder,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
