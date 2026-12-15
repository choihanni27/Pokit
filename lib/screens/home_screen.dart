import 'package:flutter/material.dart';

import '../core/activity_store.dart';
import '../core/profile_store.dart';
import '../theme/app_colors.dart';
import '../widgets/pokit_widgets.dart';
import 'activity/activity_form_screen.dart';
import 'activity/activity_list_screen.dart';
import 'analysis/analysis_screen.dart';
import 'calendar/calendar_screen.dart';
import 'explore/explore_data.dart'
    show
        Program,
        ContestApi,
        exploreStore,
        recommendPrograms,
        popularPrograms,
        mockPrograms,
        useServerContests;
import 'explore/explore_screen.dart';
import 'explore/explore_widgets.dart'
    show PosterImage, HeartButton, TagPill, openProgram;
import 'home/home_data.dart';
import 'home/home_widgets.dart';
import 'my/my_screen.dart';
import 'notification/notification_screen.dart';
import 'home/next_schedule_card.dart';
import '../core/notification_store.dart';
import 'activity/activity_detail_screen.dart';

/// 하단 탭 + 홈
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  static const _tabDir = 'assets/images/tab_icons';

  static const _tabs = [
    ('홈', 'home', Icons.home_rounded),
    ('활동', 'activities', Icons.bar_chart_rounded),
    ('분석', 'analysis', Icons.show_chart_rounded),
    ('탐색', 'search', Icons.explore_rounded),
    ('마이', 'profile', Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          _HomeTab(
            onOpenAnalysis: () => setState(() => _tab = 2), // 상위 % → 분석 탭
            onOpenExplore: () => setState(() => _tab = 3), // 더보기 → 탐색 탭
          ),
          const ActivityListScreen(),
          const AnalysisScreen(),
          const ExploreScreen(),
          const MyScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.placeholder,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          items: [
            for (final t in _tabs)
              BottomNavigationBarItem(
                label: t.$1,
                icon: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: AssetOrIcon(
                    '$_tabDir/${t.$2}_off.png',
                    t.$3,
                    size: 26,
                  ),
                ),
                activeIcon: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: AssetOrIcon('$_tabDir/${t.$2}_on.png', t.$3, size: 26),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HomeTab extends StatefulWidget {
  const _HomeTab({required this.onOpenAnalysis, required this.onOpenExplore});
  final VoidCallback onOpenAnalysis;
  final VoidCallback onOpenExplore;

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  bool _bannerClosed = false;
  bool get _hasNewNotice => notificationStore.hasUnread;
  String _recommendTab = '공모전';
  int _page = 0;

  static const _recommendTabs = ['공모전', '대회', '해커톤'];

  // 신규 활동 (서버 최신 등록순)
  List<Program> _newPrograms = [];
  bool _newLoading = useServerContests;

  @override
  void initState() {
    super.initState();
    profileStore.load(); // 내 프로필 (이름 등)
    notificationStore.load();
    exploreStore.load(); // 탐색 탭과 같은 데이터 (이미 불러왔으면 건너뜀)
    _loadNew();
  }

  Future<void> _loadNew() async {
    if (!useServerContests) {
      _newPrograms = mockPrograms.where((p) => !p.closed).toList()
        ..sort((a, b) => b.start.compareTo(a.start));
      return;
    }
    try {
      final list = await ContestApi.list(sort: 'newest', limit: 10);
      _newPrograms = list.where((p) => !p.closed).toList();
    } catch (e) {
      debugPrint('🧪 신규 활동 불러오기 실패: $e');
    }
    if (mounted) setState(() => _newLoading = false);
  }

  Future<void> _refresh() async {
    await Future.wait([
      profileStore.load(),
      notificationStore.load(),
      exploreStore.load(force: true),
      _loadNew(),
    ]);
  }

  void _openForm([ActivityCategory? category]) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ActivityFormScreen(initialCategory: category),
      ),
    );
  }

  void _openCalendar() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const CalendarScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        activityStore,
        exploreStore,
        profileStore,
        notificationStore,
      ]),
      builder: (context, _) {
        final has = !activityStore.isEmpty; // 기록한 활동이 있는지
        return SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(),
                  const SizedBox(height: 30), // 로고 ↔ 반가워요
                  _greeting(has),
                  SizedBox(height: has ? 20 : 49), // 질문 ↔ 일정 카드
                  NextScheduleCard(onTap: _openCalendar),
                  if (!has) ...[
                    const SizedBox(height: 28),
                    if (!_bannerClosed) _emptyBanner(),
                    const SizedBox(height: 28),
                    _recordGrid(),
                  ] else ...[
                    const SizedBox(height: 36),
                    _recentSection(),
                    const SizedBox(height: 40),
                    _recommendSection(),
                  ],
                  const SizedBox(height: 40),
                  SectionHeader('인기 활동', onMore: widget.onOpenExplore),
                  const SizedBox(height: 14),
                  _programRow(
                    popularPrograms.take(10).toList(),
                    badge: '인기',
                    loading: exploreStore.loading,
                  ),
                  const SizedBox(height: 40),
                  SectionHeader('신규 활동', onMore: widget.onOpenExplore),
                  const SizedBox(height: 14),
                  _programRow(_newPrograms, badge: '신규', loading: _newLoading),
                  const SizedBox(height: 40),
                  _footer(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // 로고 67x21 + 알림 24x24
  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          Image.asset(
            'assets/images/pokit_logo_text.png',
            width: 67,
            height: 21,
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationScreen()),
            ),
            child: AssetOrIcon(
              _hasNewNotice
                  ? '$homeDir/icon_bell_on.png'
                  : '$homeDir/icon_bell_off.png',
              Icons.notifications_rounded,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  // 인사말 (+ 상위 %)
  Widget _greeting(bool has) {
    final name = profileStore.name;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name.isEmpty ? '반가워요!' : '반가워요, $name님!',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: AppColors.placeholder,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '나만의 개발 경험을 기록해볼까요?',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          if (has) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: widget.onOpenAnalysis,
              child: Text.rich(
                TextSpan(
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textDark,
                  ),
                  children: [
                    const TextSpan(text: '지금까지 활동 '),
                    TextSpan(
                      text: '${activityStore.sorted().length}개',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const TextSpan(text: '를 기록했어요!  >'),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 다가오는 일정 (누르면 달력)
  Widget _scheduleCard(bool has) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        onTap: _openCalendar, // TODO: HOME-06 가장 가까운 일정 표시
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
                  has ? mockSchedule.title : '다가오는 일정을 추가해보세요',
                  style: TextStyle(
                    fontSize: 15,
                    color: has
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              if (has)
                Text(
                  'D-${mockSchedule.dDay}',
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
  }

  // 빈 포트폴리오 안내
  Widget _emptyBanner() {
    return Container(
      color: const Color(0xFFF7F8FA),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () => setState(() => _bannerClosed = true),
              child: const Icon(
                Icons.close_rounded,
                size: 22,
                color: AppColors.placeholder,
              ),
            ),
          ),
          const AssetOrIcon(
            '$homeDir/icon_folder.png',
            Icons.folder_rounded,
            size: 40,
          ),
          const SizedBox(height: 10),
          const Text(
            '아직 포트폴리오가 비어있어요',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '나의 개발 경험을 하나씩 기록해보세요.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),
          PokitButton(text: '기록하기', onPressed: () => _openForm()),
        ],
      ),
    );
  }

  // 이런 활동을 기록할 수 있어요
  Widget _recordGrid() {
    const gap = 10.0;
    const order = [
      ActivityCategory.project,
      ActivityCategory.award,
      ActivityCategory.certificate,
      ActivityCategory.activity,
    ];

    Widget button(ActivityCategory c) {
      return Expanded(
        child: GestureDetector(
          onTap: () => _openForm(c),
          child: Container(
            height: 55,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AssetOrIcon(c.iconAsset, c.fallbackIcon, size: 34),
                const SizedBox(width: 8),
                Text(
                  c.label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    height: 1.0,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('이런 활동을 기록할 수 있어요'),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              Row(
                children: [
                  button(order[0]),
                  const SizedBox(width: gap),
                  button(order[1]),
                ],
              ),
              const SizedBox(height: gap),
              Row(
                children: [
                  button(order[2]),
                  const SizedBox(width: gap),
                  button(order[3]),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 최근 활동 (날짜가 최근인 순)
  Widget _recentSection() {
    final list = activityStore.recent();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('최근 활동'),
        const SizedBox(height: 14),
        SizedBox(
          height: 150,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ActivityDetailScreen(activity: list[i]),
                ),
              ),
              child: RecentActivityCard(list[i]),
            ),
          ),
        ),
      ],
    );
  }

  // AI 맞춤 추천 (서버 추천 → 없으면 모집 중 공고)
  Widget _recommendSection() {
    final list = recommendPrograms
        .where((p) => p.category == _recommendTab)
        .toList();
    final page = _page < list.length ? _page : 0;

    Widget body;
    if (exploreStore.loading && exploreStore.all.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: _skeleton(height: 290, radius: 16),
      );
    } else if (exploreStore.error != null && exploreStore.all.isEmpty) {
      body = _errorBox(height: 290);
    } else if (list.isEmpty) {
      body = _emptyBox('추천할 $_recommendTab가 아직 없어요', height: 290);
    } else {
      body = PageView.builder(
        key: ValueKey(_recommendTab),
        itemCount: list.length,
        onPageChanged: (i) => setState(() => _page = i),
        itemBuilder: (_, i) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _RecommendProgramCard(list[i]),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader('추천 활동', caption: '${profileStore.callName}님을 위한'),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              for (final t in _recommendTabs)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _recommendTab = t;
                      _page = 0;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: _recommendTab == t
                            ? const Color(0xFF222222)
                            : AppColors.disabledBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        t,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: _recommendTab == t
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(height: 290, child: body),
        const SizedBox(height: 12),
        if (list.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < list.length; i++)
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == page ? AppColors.textDark : AppColors.line,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  // 인기/신규 가로 목록
  Widget _programRow(
    List<Program> list, {
    required String badge,
    required bool loading,
  }) {
    if (loading && list.isEmpty) {
      return SizedBox(
        height: 240,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: 3,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, __) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _skeleton(width: 154, height: 113, radius: 12),
              const SizedBox(height: 12),
              _skeleton(width: 120, height: 16, radius: 4),
              const SizedBox(height: 8),
              _skeleton(width: 80, height: 14, radius: 4),
            ],
          ),
        ),
      );
    }
    if (exploreStore.error != null && list.isEmpty) {
      return _errorBox(height: 240);
    }
    if (list.isEmpty) return _emptyBox('지금 모집 중인 활동이 없어요', height: 240);

    return SizedBox(
      height: 240,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) => _HomeProgramCard(list[i], badge: badge),
      ),
    );
  }

  // 로딩용 회색 박스
  Widget _skeleton({double? width, required double height, double radius = 8}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget _emptyBox(String text, {required double height}) {
    return SizedBox(
      height: height,
      child: Center(
        child: Text(
          text,
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
      ),
    );
  }

  Widget _errorBox({required double height}) {
    return SizedBox(
      height: height,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            exploreStore.error ?? '공고를 불러오지 못했어요.',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _refresh,
            child: const Text(
              '다시 시도',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 하단 회색 로고
  Widget _footer() {
    return Container(
      height: 110,
      color: const Color(0xFFF7F8FA),
      alignment: Alignment.center,
      child: Image.asset(
        'assets/images/pokit_logo_text.png',
        width: 60,
        color: const Color(0xFFC4C6CC),
        colorBlendMode: BlendMode.srcIn,
      ),
    );
  }
}

/// D-9 / 오늘 마감 / 상시
String _dDayText(Program p) {
  if (!p.deadlineKnown) return '상시';
  if (p.dDay == 0) return '오늘 마감';
  return 'D-${p.dDay}';
}

/// AI 맞춤 추천 큰 카드
class _RecommendProgramCard extends StatelessWidget {
  const _RecommendProgramCard(this.p);
  final Program p;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openProgram(context, p),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                PosterImage(p.poster, height: 195, radius: 0),
                Positioned(top: 12, right: 12, child: HeartButton(p.id)),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          p.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _dDayText(p),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFF4D4D),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    p.host,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 인기/신규 작은 카드
class _HomeProgramCard extends StatelessWidget {
  const _HomeProgramCard(this.p, {required this.badge});
  final Program p;
  final String badge; // 인기 / 신규

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openProgram(context, p),
      child: SizedBox(
        width: 154,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                PosterImage(p.poster, width: 154, height: 113),
                Positioned(
                  top: 8,
                  right: 8,
                  child: HeartButton(p.id, size: 24),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 4,
              children: [
                TagPill(badge, small: true),
                TagPill(p.category, small: true),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              p.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              p.host,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _dDayText(p),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
