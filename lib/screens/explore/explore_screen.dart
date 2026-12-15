import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../calendar/calendar_screen.dart';
import '../home/home_data.dart' show mockUserName;
import 'explore_data.dart';
import 'explore_widgets.dart';
import 'search_result_view.dart';

/// 하단 탭 "탐색"
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  String? _query; // null = 탐색 첫 화면, 값 있으면 검색 결과

  @override
  void initState() {
    super.initState();
    exploreStore.load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _search(String q) {
    final t = q.trim();
    if (t.isEmpty) return;
    exploreStore.addRecent(t);
    _ctrl.text = t;
    _focus.unfocus();
    setState(() => _query = t);
  }

  void _backToMain() {
    _ctrl.clear();
    _focus.unfocus();
    setState(() => _query = null);
  }

  void _openCalendar() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const CalendarScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: GestureDetector(
          onTap: () => _focus.unfocus(),
          behavior: HitTestBehavior.translucent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _searchBar(),
              Expanded(
                child: _query == null
                    ? _main()
                    : SearchResultView(key: ValueKey(_query), query: _query!),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────── 검색창 ─────────
  Widget _searchBar() {
    final searching = _query != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(searching ? 4 : 20, 12, 8, 12),
      child: Row(
        children: [
          if (searching)
            IconButton(
              onPressed: _backToMain,
              icon: const Icon(Icons.arrow_back_ios_new, size: 22),
            ),
          Expanded(
            child: Container(
              height: 50,
              padding: const EdgeInsets.only(left: 20, right: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      focusNode: _focus,
                      textInputAction: TextInputAction.search,
                      onSubmitted: _search,
                      style: const TextStyle(
                        fontSize: 17,
                        color: AppColors.textPrimary,
                      ),
                      decoration: const InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: '검색어를 입력하세요.',
                        hintStyle: TextStyle(
                          fontSize: 17,
                          color: AppColors.placeholder,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: searching
                        ? () {
                            _ctrl.clear();
                            _focus.requestFocus();
                          }
                        : () => _search(_ctrl.text),
                    icon: Icon(
                      searching ? Icons.close_rounded : Icons.search_rounded,
                      size: 26,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: _openCalendar,
            icon: const Icon(
              Icons.calendar_today_outlined,
              size: 26,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ───────── 탐색 첫 화면 ─────────
  Widget _main() {
    return ListenableBuilder(
      listenable: exploreStore,
      builder: (context, _) {
        return RefreshIndicator(
          onRefresh: () => exploreStore.load(force: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              if (exploreStore.recent.isNotEmpty) ...[
                const SizedBox(height: 8),
                _recentSection(),
                const SizedBox(height: 36),
              ],
              _popularKeywords(),
              const SizedBox(height: 36),
              ExploreSectionHeader('$mockUserName님을 위한 추천', onMore: () {}),
              const SizedBox(height: 16),
              _cardRow(recommendPrograms),
              const SizedBox(height: 40),
              ExploreSectionHeader('지금 인기있는 활동', onMore: () {}),
              const SizedBox(height: 16),
              _cardRow(popularPrograms),
            ],
          ),
        );
      },
    );
  }

  Widget _recentSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              const Text(
                '최근 검색어',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: exploreStore.clearRecent,
                child: const Text(
                  '전체삭제',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: exploreStore.recent.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final q = exploreStore.recent[i];
              return Container(
                padding: const EdgeInsets.only(left: 16, right: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(23),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () => _search(q),
                      child: Text(
                        q,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => exploreStore.removeRecent(q),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _popularKeywords() {
    final ranking = keywordRanking;

    Widget item((int, String, int) k) {
      final (rank, word, change) = k;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _search(word),
        child: SizedBox(
          height: 50,
          child: Row(
            children: [
              SizedBox(
                width: 26,
                child: Text(
                  '$rank',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: rank <= 3
                        ? const Color(0xFF038AFE)
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  word,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Text(
                change > 0
                    ? '▲$change'
                    : change < 0
                    ? '▼${-change}'
                    : '-',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: change > 0
                      ? const Color(0xFFFF3B5C)
                      : change < 0
                      ? const Color(0xFF038AFE)
                      : AppColors.placeholder,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '인기 검색어',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (ranking.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                exploreStore.loading ? '불러오는 중...' : '아직 인기 검색어가 없어요',
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [for (final k in ranking.take(5)) item(k)],
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    children: [for (final k in ranking.skip(5)) item(k)],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _cardRow(List<Program> list) {
    if (list.isEmpty) {
      return SizedBox(
        height: 120,
        child: Center(
          child: exploreStore.loading
              ? const CircularProgressIndicator(strokeWidth: 2.5)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      exploreStore.error ?? '지금 모집 중인 활동이 없어요',
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (exploreStore.error != null)
                      TextButton(
                        onPressed: () => exploreStore.load(force: true),
                        child: const Text('다시 시도'),
                      ),
                  ],
                ),
        ),
      );
    }
    return SizedBox(
      height: 320,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) => ProgramCard(list[i]),
      ),
    );
  }
}
