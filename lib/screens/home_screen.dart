import 'package:flutter/material.dart';

import '../core/activity_store.dart';
import '../theme/app_colors.dart';
import '../widgets/pokit_widgets.dart';
import 'activity/activity_form_screen.dart';
import 'activity/activity_list_screen.dart';
import 'analysis/analysis_screen.dart';
import 'calendar/calendar_screen.dart';
import 'explore/explore_screen.dart';
import 'home/home_data.dart';
import 'home/home_widgets.dart';
import 'my/my_screen.dart';
import 'notification/notification_screen.dart';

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
          // 홈에서 "상위 %" 누르면 분석 탭(2번)으로 이동
          _HomeTab(onOpenAnalysis: () => setState(() => _tab = 2)),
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
  const _HomeTab({required this.onOpenAnalysis});
  final VoidCallback onOpenAnalysis;

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  bool _bannerClosed = false;
  bool _hasNewNotice = true; // TODO: 새 알림 여부 (Supabase)
  String _recommendTab = '대회';
  int _page = 0;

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
      listenable: activityStore,
      builder: (context, _) {
        final has = !activityStore.isEmpty; // 기록한 활동이 있는지
        return SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(),
                const SizedBox(height: 30), // 로고 ↔ 반가워요
                _greeting(has),
                SizedBox(height: has ? 20 : 49), // 질문 ↔ 일정 카드
                _scheduleCard(has),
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
                SectionHeader('인기 활동', onMore: () {}),
                const SizedBox(height: 14),
                _contestRow(mockPopular),
                const SizedBox(height: 40),
                SectionHeader('신규 활동', onMore: () {}),
                const SizedBox(height: 14),
                _contestRow(mockNew),
                const SizedBox(height: 40),
                _footer(),
              ],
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '반가워요, $mockUserName님!',
            style: TextStyle(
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
              onTap: widget.onOpenAnalysis, // 분석 탭으로 이동
              child: const Text.rich(
                TextSpan(
                  style: TextStyle(fontSize: 15, color: AppColors.textDark),
                  children: [
                    TextSpan(text: '현재 상위 '),
                    TextSpan(
                      text: '$mockRankPercent%',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    TextSpan(text: '에요!  >'),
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

  // 이런 활동을 기록할 수 있어요 (누르면 그 카테고리가 선택된 기록 화면)
  Widget _recordGrid() {
    const gap = 10.0; // 가로·세로 간격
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
            itemBuilder: (_, i) => RecentActivityCard(list[i]),
          ),
        ),
      ],
    );
  }

  // AI 맞춤 추천
  Widget _recommendSection() {
    final list = mockRecommend[_recommendTab] ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('AI 맞춤 추천 활동', caption: '$mockUserName님을 위한'),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              for (final t in mockRecommend.keys)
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
        SizedBox(
          height: 290,
          child: PageView.builder(
            key: ValueKey(_recommendTab),
            itemCount: list.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: RecommendCard(list[i]),
            ),
          ),
        ),
        const SizedBox(height: 12),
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
                  color: i == _page ? AppColors.textDark : AppColors.line,
                ),
              ),
          ],
        ),
      ],
    );
  }

  // 인기/신규 가로 목록
  Widget _contestRow(List<Contest> list) {
    return SizedBox(
      height: 240,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) => ContestCard(list[i]),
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
