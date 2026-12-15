import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/activity_store.dart';
import '../../core/app_state.dart';
import '../../core/notification_store.dart';
import '../../core/profile_store.dart';
import '../../theme/app_colors.dart';
import '../explore/explore_data.dart' show exploreStore;
import '../home/home_data.dart' show mockRankPercent;
import '../start_screen.dart';
import 'job_setting_screen.dart';
import 'bookmark_screen.dart';

const myDir = 'assets/images/my';
const appVersion = '1.0.0';

class PokitBadge {
  const PokitBadge({
    required this.name,
    required this.image,
    required this.icon,
    required this.color,
    this.earned = true,
  });
  final String name;
  final String image; // 피그마에서 export한 배지 PNG
  final IconData icon; // 이미지 없을 때 대신 보여줄 아이콘
  final Color color;
  final bool earned;
}

/// TODO(백엔드): 획득한 배지 불러오기 (서버 API 없음)
const mockBadges = [
  PokitBadge(
    name: '첫 프로젝트',
    image: '$myDir/badge_project.png',
    icon: Icons.code_rounded,
    color: Color(0xFF4FC3F7),
  ),
  PokitBadge(
    name: '해커톤 도전',
    image: '$myDir/badge_hackathon.png',
    icon: Icons.lightbulb_rounded,
    color: Color(0xFF6EC8F5),
  ),
  PokitBadge(
    name: '자격증 취득',
    image: '$myDir/badge_certificate.png',
    icon: Icons.card_membership_rounded,
    color: Color(0xFF8B7CF6),
  ),
  PokitBadge(
    name: '첫 수상',
    image: '$myDir/badge_award.png',
    icon: Icons.emoji_events_rounded,
    color: Color(0xFF4FC3F7),
    earned: false,
  ),
];

/// 하단 탭 "마이"
class MyScreen extends StatelessWidget {
  const MyScreen({super.key});

  void _soon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('준비 중이에요.')));
  }

  void _openJobSetting(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const JobSettingScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final earnedCount = mockBadges.where((b) => b.earned).length;

    return Material(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: profileStore,
          builder: (context, _) => RefreshIndicator(
            onRefresh: profileStore.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 24),
                _profile(),
                const SizedBox(height: 20),
                _statsCard(earnedCount),
                const SizedBox(height: 28),
                _badgeSection(context),
                _divider(),
                _groupTitle('나의 활동 관리'),
                _menu('희망 직무 설정', () => _openJobSetting(context)),
                _menu(
                  '찜한 활동',
                  () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BookmarkScreen()),
                  ),
                ),
                _menu('카테고리 설정', () => _soon(context)),
                _menu('포트폴리오 내보내기', () => _soon(context)),
                _menu('AI 분석 리포트 보관함', () => _soon(context)),
                _divider(),
                _groupTitle('앱 설정'),
                _menu('알림 설정', () => _soon(context)),
                _menu('계정 및 보안', () => _openAccount(context)),
                _menu('공지사항 및 고객센터', () => _soon(context)),
                _menu('버전 정보', () => _showVersion(context)),
                const SizedBox(height: 32),
                _footer(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ───────── 프로필 ─────────
  /// 미림마이스터고등학교 2학년 · 프론트엔드
  String _subText() {
    if (profileStore.loading && profileStore.profile == null) {
      return '불러오는 중...';
    }
    final parts = [
      if (profileStore.schoolText.isNotEmpty) profileStore.schoolText,
      if ((profileStore.jobName ?? '').isNotEmpty) profileStore.jobName!,
    ];
    return parts.isEmpty ? '프로필 정보가 없어요' : parts.join(' · ');
  }

  Widget _profile() {
    final name = profileStore.name;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: Color(0xFFF2F4F7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_rounded,
              size: 30,
              color: Color(0xFFC4C8D0),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? '회원' : name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _subText(),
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
    );
  }

  // ───────── 배지 / 상위 ─────────
  Widget _statsCard(int earnedCount) {
    Widget stat(String label, String value) => Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 76,
        decoration: BoxDecoration(
          color: const Color(0xFFF5F6F8),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            stat('배지', '$earnedCount개'),
            Container(width: 1, height: 36, color: const Color(0xFFDDE0E5)),
            stat('상위', '$mockRankPercent%'), // TODO(백엔드): 상위 % API 없음
          ],
        ),
      ),
    );
  }

  // ───────── 내 배지 ─────────
  Widget _badgeSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => _soon(context), // TODO: 배지 전체 보기
          child: const Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 16, 4),
            child: Row(
              children: [
                Text(
                  '내 배지',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Spacer(),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 28,
                  color: AppColors.textPrimary,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 90,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: mockBadges.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _BadgeImage(mockBadges[i]),
          ),
        ),
      ],
    );
  }

  // ───────── 메뉴 ─────────
  Widget _groupTitle(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),
  );

  Widget _menu(String text, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 52,
        child: Padding(
          padding: const EdgeInsets.only(left: 20, right: 16),
          child: Row(
            children: [
              Text(
                text,
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.chevron_right_rounded,
                size: 26,
                color: AppColors.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider() => Container(
    height: 1,
    margin: const EdgeInsets.fromLTRB(20, 24, 20, 24),
    color: AppColors.border,
  );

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

  // ───────── 계정 및 보안 ─────────
  void _openAccount(BuildContext context) {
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
                title: const Text('로그아웃', style: TextStyle(fontSize: 16)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _logout(context);
                },
              ),
              ListTile(
                title: const Text(
                  '회원 탈퇴',
                  style: TextStyle(fontSize: 16, color: AppColors.error),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _soon(context); // TODO: PROFILE-05 비밀번호 확인 후 탈퇴
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// AUTH-03 로그아웃
  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          '로그아웃 할까요?',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('로그아웃'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    if (supabaseReady) {
      await Supabase.instance.client.auth.signOut();
    }

    // 이전 사용자 정보 비우기 (다른 계정으로 로그인할 때 섞이지 않게)
    profileStore.clear();
    activityStore.clear();
    notificationStore.clear();
    exploreStore.recommended = [];
    exploreStore.loaded = false;

    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const StartScreen()),
      (_) => false,
    );
  }

  void _showVersion(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          '버전 정보',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        content: const Text('현재 버전 $appVersion'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }
}

/// 육각형 배지 (PNG 없으면 직접 그린 육각형)
class _BadgeImage extends StatelessWidget {
  const _BadgeImage(this.b);
  final PokitBadge b;

  @override
  Widget build(BuildContext context) {
    final child = Image.asset(
      b.image,
      width: 80,
      height: 90,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => ClipPath(
        clipper: _HexagonClipper(),
        child: Container(
          width: 80,
          height: 90,
          color: b.color,
          alignment: Alignment.center,
          child: Icon(b.icon, size: 36, color: Colors.white),
        ),
      ),
    );
    // 아직 못 받은 배지는 흐리게
    return Opacity(opacity: b.earned ? 1 : 0.3, child: child);
  }
}

class _HexagonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size s) {
    final w = s.width, h = s.height;
    return Path()
      ..moveTo(w / 2, 0)
      ..lineTo(w, h * 0.25)
      ..lineTo(w, h * 0.75)
      ..lineTo(w / 2, h)
      ..lineTo(0, h * 0.75)
      ..lineTo(0, h * 0.25)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
