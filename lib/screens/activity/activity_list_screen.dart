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

  @override
  void initState() {
    super.initState();
    activityStore.load(); // 홈 들어올 때 하단 탭이 같이 만들어져서 여기서 불러옴
  }

  void _openForm([Activity? editing]) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ActivityFormScreen(initial: editing),
      ),
    );
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  // 카드 누르면 수정/삭제 (TODO: ACTIVITY-05 상세 화면)
  void _openActions(Activity a) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('수정하기', style: TextStyle(fontSize: 16)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _openForm(a);
                },
              ),
              ListTile(
                title: const Text(
                  '삭제하기',
                  style: TextStyle(fontSize: 16, color: AppColors.error),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _confirmDelete(a);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Activity a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          '이 활동을 삭제할까요?',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        content: const Text('삭제한 활동은 되돌릴 수 없어요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('삭제', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await activityStore.remove(a.id);
      if (mounted) _snack('활동을 삭제했어요.');
    } on ActivityApiException catch (e) {
      if (mounted) _snack(e.message);
    }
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
                child: RefreshIndicator(
                  onRefresh: () => activityStore.load(force: true),
                  child: _body(list),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _body(List<Activity> list) {
    // 처음 불러오는 중
    if (activityStore.loading && list.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    // 실패 / 비어있음 (당겨서 새로고침 되도록 ListView 사용)
    if (list.isEmpty) {
      final failed = activityStore.error != null;
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 300,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  failed ? activityStore.error! : '아직 기록한 활동이 없어요',
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (failed) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => activityStore.load(force: true),
                    child: const Text(
                      '다시 시도',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      // 좌우 20 → iPhone 17에서 카드 너비 353
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      itemCount: list.length,
      // 목록 간 거리 6
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder: (_, i) =>
          _ActivityCard(list[i], onTap: () => _openActions(list[i])),
    );
  }

  // ───────── 상단 제목 ─────────
  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
      child: Row(
        children: [
          const Text(
            '활동기록',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600, // SemiBold
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: () {}, // TODO: 활동 검색 (GET /activities/me?q=)
            icon: const Icon(
              Icons.search_rounded,
              size: 28,
              color: AppColors.textPrimary,
            ),
          ),
          IconButton(
            onPressed: () => _openForm(),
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

  // ───────── 카테고리 탭 ─────────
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
                AssetOrIcon(c.iconAsset, c.fallbackIcon, size: 19), // 19*19
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w400, // Regular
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

  // ───────── 총 N개 활동 + 정렬 (높이 44) ─────────
  Widget _toolbar(int count) {
    return SizedBox(
      height: 44,
      child: Padding(
        padding: const EdgeInsets.only(left: 20, right: 12),
        child: Row(
          children: [
            Text(
              '총 $count개 활동',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w400, // Regular
                color: AppColors.textDark,
              ),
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
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _newestFirst ? '최신순' : '오래된 순',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400, // Regular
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
    final bg = inProgress ? const Color(0xFF038AFE) : const Color(0xFFECEFF4);
    final fg = inProgress ? Colors.white : const Color(0xFF8F8F9B);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        inProgress ? '진행 중' : '완료',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600, // SemiBold
          color: fg,
        ),
      ),
    );
  }
}

/// 활동 카드 (353 * 126, radius 20)
class _ActivityCard extends StatelessWidget {
  const _ActivityCard(this.a, {required this.onTap});
  final Activity a;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 126,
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
                      fontSize: 18,
                      fontWeight: FontWeight.w500, // Medium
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
                  fontSize: 12,
                  fontWeight: FontWeight.w400, // Regular
                  color: AppColors.placeholder,
                ),
              ),
            ],
            // 남는 공간을 채워서 날짜 줄을 항상 카드 아래에 붙임
            const Spacer(),
            Row(
              children: [
                Text(
                  periodText(a),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400, // Regular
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
                    fontWeight: FontWeight.w400, // Regular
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
