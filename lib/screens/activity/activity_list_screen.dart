import 'package:flutter/material.dart';

import '../../core/activity_store.dart';
import '../../theme/app_colors.dart';
import '../home/home_widgets.dart';
import 'activity_form_screen.dart';

/// 하단 탭 "활동" → 활동기록
class ActivityListScreen extends StatefulWidget {
  const ActivityListScreen({super.key});

  @override
  State<ActivityListScreen> createState() => _ActivityListScreenState();
}

class _ActivityListScreenState extends State<ActivityListScreen> {
  ActivityCategory? _filter; // null = 전체
  bool _newestFirst = true;

  static const _tabOrder = [
    ActivityCategory.project,
    ActivityCategory.award,
    ActivityCategory.certificate,
    ActivityCategory.activity,
  ];

  void _openForm() {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const ActivityFormScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: activityStore,
        builder: (context, _) {
          final list = activityStore.sorted(
            newestFirst: _newestFirst,
            category: _filter,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(),
              _tabs(),
              const Divider(height: 1, thickness: 1, color: AppColors.border),
              _toolbar(list.length),
              const Divider(height: 1, thickness: 1, color: AppColors.border),
              Expanded(
                child: list.isEmpty
                    ? const Center(
                        child: Text(
                          '아직 기록한 활동이 없어요',
                          style: TextStyle(
                            fontSize: 15,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => _ActivityCard(list[i]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
      child: Row(
        children: [
          const Text(
            '활동기록',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: () {}, // TODO: 활동 검색
            icon: const Icon(
              Icons.search_rounded,
              size: 28,
              color: AppColors.textPrimary,
            ),
          ),
          IconButton(
            onPressed: _openForm,
            icon: const Icon(
              Icons.add_rounded,
              size: 32,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabs() {
    Widget tab(String label, ActivityCategory? c) {
      final selected = _filter == c;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _filter = c),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? AppColors.textPrimary : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (c != null) ...[
                AssetOrIcon(c.iconAsset, c.fallbackIcon, size: 20),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        children: [tab('전체', null), for (final c in _tabOrder) tab(c.label, c)],
      ),
    );
  }

  Widget _toolbar(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 12, 2),
      child: Row(
        children: [
          Text(
            '총 $count개 활동',
            style: const TextStyle(fontSize: 15, color: AppColors.textDark),
          ),
          const Spacer(),
          PopupMenuButton<bool>(
            onSelected: (v) => setState(() => _newestFirst = v),
            color: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 4,
            offset: const Offset(0, 40),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            itemBuilder: (_) => <PopupMenuEntry<bool>>[
              const PopupMenuItem<bool>(
                enabled: false,
                height: 32,
                child: Text(
                  '정렬',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              _sortItem('최신순', true),
              _sortItem('오래된 순', false),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _newestFirst ? '최신순' : '오래된 순',
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: AppColors.textDark,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<bool> _sortItem(String label, bool value) {
    final selected = _newestFirst == value;
    return PopupMenuItem<bool>(
      value: value,
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Container(
        width: 140,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.fieldBg : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            if (selected)
              const Icon(
                Icons.check_rounded,
                size: 18,
                color: AppColors.textDark,
              ),
          ],
        ),
      ),
    );
  }
}

/// 진행 중 / 완료 배지
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.inProgress, {super.key});
  final bool inProgress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: inProgress ? AppColors.primary : const Color(0xFFEDEEF2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        inProgress ? '진행 중' : '완료',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: inProgress ? Colors.white : AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard(this.a);
  final Activity a;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {}, // TODO: ACTIVITY-05 상세 화면
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 20, 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    a.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(a.inProgress),
              ],
            ),
            if (a.tags.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                a.tags.map((t) => '#$t').join(' '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.placeholder,
                ),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Text(
                  periodText(a),
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                  ),
                ),
                const Spacer(),
                AssetOrIcon(
                  a.category.iconAsset,
                  a.category.fallbackIcon,
                  size: 18,
                ),
                const SizedBox(width: 4),
                Text(
                  a.category.label,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
