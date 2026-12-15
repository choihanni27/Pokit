import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/schedule_store.dart';
import '../../theme/app_colors.dart';
import '../../widgets/pokit_widgets.dart';
import '../calendar/schedule_form_screen.dart';
import 'explore_data.dart';
import 'explore_widgets.dart';

enum SortType {
  recommend('추천순'),
  newest('최신순'),
  popular('인기순'),
  deadline('마감임박순');

  const SortType(this.label);
  final String label;
}

const _joinOptions = ['개인', '팀', '전체'];
const _dueOptions = ['모집 중', '마감 임박', '오늘 마감'];
const _defaultJoin = '전체';
const _defaultDue = '모집 중';

/// 검색 결과 (탐색 탭 안에서 보여줌)
class SearchResultView extends StatefulWidget {
  const SearchResultView({super.key, required this.query});
  final String query;

  @override
  State<SearchResultView> createState() => _SearchResultViewState();
}

class _SearchResultViewState extends State<SearchResultView> {
  static const _tabs = ['전체', '공모전', '해커톤', '대회'];

  String _tab = '전체';
  SortType _sort = SortType.recommend;
  String _join = _defaultJoin;
  String _due = _defaultDue;

  // 서버 검색 결과
  bool _loading = useServerContests;
  String? _error;
  List<Program> _fetched = [];

  bool get _filtered => _join != _defaultJoin || _due != _defaultDue;

  @override
  void initState() {
    super.initState();
    if (useServerContests) _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await ContestApi.list(q: widget.query);
      if (mounted) setState(() => _fetched = r);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e is ApiException ? e.message : '검색에 실패했어요.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Program> _results() {
    var list = useServerContests
        ? _fetched.where((p) => !p.closed).toList()
        : searchPrograms(widget.query);
    if (_tab != '전체') {
      list = list.where((p) => p.category == _tab).toList();
    }
    if (_join != '전체') {
      list = list.where((p) => p.participation.contains(_join)).toList();
    }
    list = list
        .where(
          (p) => switch (_due) {
            '마감 임박' => p.deadlineKnown && p.dDay <= 7,
            '오늘 마감' => p.deadlineKnown && p.dDay == 0,
            _ => true,
          },
        )
        .toList();
    switch (_sort) {
      case SortType.recommend:
        break; // TODO: AI 추천 점수순
      case SortType.newest:
        list.sort((a, b) => b.start.compareTo(a.start));
      case SortType.popular:
        list.sort((a, b) => b.views.compareTo(a.views));
      case SortType.deadline:
        list.sort((a, b) => a.deadline.compareTo(b.deadline));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([exploreStore, scheduleStore]),
      builder: (context, _) {
        final list = _results();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _tabBar(),
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            _toolbar(list.length),
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            Expanded(child: _body(list)),
          ],
        );
      },
    );
  }

  Widget _body(List<Program> list) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2.5));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textSecondary,
              ),
            ),
            TextButton(onPressed: _fetch, child: const Text('다시 시도')),
          ],
        ),
      );
    }
    if (list.isEmpty) {
      return const Center(
        child: Text(
          '검색 결과가 없어요',
          style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 20,
        mainAxisExtent: 392,
      ),
      itemCount: list.length,
      itemBuilder: (_, i) => _GridCard(list[i]),
    );
  }

  // ───────── 전체 / 공모전 / 해커톤 / 대회 ─────────
  Widget _tabBar() {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          for (final t in _tabs)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _tab = t),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: _tab == t
                            ? AppColors.textPrimary
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Text(
                    t,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: _tab == t ? FontWeight.w600 : FontWeight.w400,
                      color: _tab == t
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ───────── 총 N개 + 정렬 + 필터 ─────────
  Widget _toolbar(int count) {
    return SizedBox(
      height: 44,
      child: Padding(
        padding: const EdgeInsets.only(left: 20, right: 12),
        child: Row(
          children: [
            Text(
              '총 $count개 활동',
              style: const TextStyle(fontSize: 15, color: AppColors.textDark),
            ),
            const Spacer(),
            PopupMenuButton<SortType>(
              onSelected: (v) => setState(() => _sort = v),
              color: Colors.white,
              surfaceTintColor: Colors.transparent,
              elevation: 4,
              offset: const Offset(0, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              itemBuilder: (_) => <PopupMenuEntry<SortType>>[
                const PopupMenuItem<SortType>(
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
                for (final s in SortType.values) _sortItem(s),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _sort.label,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: AppColors.textDark,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _openFilter,
              child: Row(
                children: [
                  Text(
                    '필터',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: _filtered ? FontWeight.w600 : FontWeight.w400,
                      color: _filtered ? AppColors.primary : AppColors.textDark,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: _filtered ? AppColors.primary : AppColors.textDark,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<SortType> _sortItem(SortType s) {
    final selected = _sort == s;
    return PopupMenuItem<SortType>(
      value: s,
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Container(
        width: 160,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.fieldBg : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Text(
              s.label,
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

  // ───────── 필터 시트 ─────────
  Future<void> _openFilter() async {
    var join = _join;
    var due = _due;

    final applied = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          Widget chip(String label, bool selected, VoidCallback onTap) {
            return GestureDetector(
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.border,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? AppColors.primary : AppColors.textDark,
                  ),
                ),
              ),
            );
          }

          Widget title(String t) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              t,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: AppColors.textDark,
              ),
            ),
          );

          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 56,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        left: 8,
                        child: IconButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          icon: const Icon(Icons.close_rounded, size: 26),
                        ),
                      ),
                      const Text(
                        '필터',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title('참가 방식'),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final o in _joinOptions)
                            chip(o, join == o, () => setSheet(() => join = o)),
                        ],
                      ),
                      const SizedBox(height: 24),
                      title('마감일'),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final o in _dueOptions)
                            chip(o, due == o, () => setSheet(() => due = o)),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 20, 8),
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => setSheet(() {
                          join = _defaultJoin;
                          due = _defaultDue;
                        }),
                        icon: const Icon(
                          Icons.refresh_rounded,
                          size: 24,
                          color: AppColors.textPrimary,
                        ),
                        label: const Text(
                          '선택 초기화',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: PokitButton(
                            text: '적용하기',
                            onPressed: () => Navigator.of(ctx).pop(true),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (applied == true) {
      setState(() {
        _join = join;
        _due = due;
      });
    }
  }
}

/// 검색 결과 2열 카드
class _GridCard extends StatelessWidget {
  const _GridCard(this.p);
  final Program p;

  void _toggleCalendar(BuildContext context, bool added) {
    if (added) {
      scheduleStore.removeProgram(p.id);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('캘린더에서 삭제했어요.')));
    } else {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => ScheduleFormScreen(program: p)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final added = scheduleStore.hasProgram(p.id);
    return GestureDetector(
      onTap: () => openProgram(context, p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              PosterImage(p.poster, height: 220),
              Positioned(top: 10, left: 10, child: DdayBadge(p.dDay)),
              Positioned(top: 8, right: 8, child: HeartButton(p.id)),
            ],
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => _toggleCalendar(context, added),
            child: Container(
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: added ? const Color(0xFF4A4A4F) : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: added ? null : Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    added
                        ? Icons.event_available_rounded
                        : Icons.calendar_today_outlined,
                    size: 16,
                    color: added ? Colors.white : AppColors.textDark,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    added ? '캘린더에 추가됨' : '캘린더에 추가',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: added ? Colors.white : AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [for (final t in p.tags) TagPill(t, small: true)],
          ),
          const SizedBox(height: 8),
          Text(
            p.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              height: 1.35,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            p.host,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
