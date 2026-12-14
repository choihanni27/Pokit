import 'package:flutter/material.dart';

/// 홈 화면 이미지 폴더
const homeDir = 'assets/images/home';

class Schedule {
  const Schedule(this.title, this.dDay);
  final String title;
  final int dDay;
}

class RecentActivity {
  const RecentActivity({
    required this.category,
    required this.iconAsset,
    required this.fallbackIcon,
    required this.title,
    required this.period,
    this.inProgress = false,
  });
  final String category;
  final String iconAsset;
  final IconData fallbackIcon;
  final String title;
  final String period;
  final bool inProgress;
}

class Contest {
  const Contest({
    required this.title,
    required this.org,
    required this.posterAsset,
    this.tags = const [],
    this.views = 0,
    this.dDay,
    this.field = '',
  });
  final String title;
  final String org;
  final String posterAsset;
  final List<String> tags;
  final int views;
  final int? dDay;
  final String field;
}

class RecordCategory {
  const RecordCategory(this.label, this.iconAsset, this.fallbackIcon);
  final String label;
  final String iconAsset;
  final IconData fallbackIcon;
}

const _onboardingDir = 'assets/images/onboarding_icons';

const recordCategories = [
  RecordCategory(
    '프로젝트',
    '$_onboardingDir/Hackathon_icon.png',
    Icons.laptop_mac_rounded,
  ),
  RecordCategory(
    '수상내역',
    '$_onboardingDir/External-Competitions_icon.png',
    Icons.emoji_events_rounded,
  ),
  RecordCategory(
    '자격증',
    '$_onboardingDir/Certification_icon.png',
    Icons.verified_rounded,
  ),
  RecordCategory(
    '대외활동',
    '$_onboardingDir/Extracurricular-Activities_icon.png',
    Icons.groups_rounded,
  ),
];

// ───────── 임시 데이터 (TODO: Supabase에서 불러오기) ─────────
const mockUserName = '유민';
const mockRankPercent = 63;
const mockSchedule = Schedule('제 10회 청소년 해커톤', 365);

const mockRecent = [
  RecentActivity(
    category: '프로젝트',
    iconAsset: '$_onboardingDir/Hackathon_icon.png',
    fallbackIcon: Icons.laptop_mac_rounded,
    title: '개인 포트폴리오 웹사이트',
    period: '2026.03.20 ~',
    inProgress: true,
  ),
  RecentActivity(
    category: '수상내역',
    iconAsset: '$homeDir/icon_award.png',
    fallbackIcon: Icons.emoji_events_rounded,
    title: '제 10회 STAC 공모전 수상',
    period: '~ 2026.04.12',
  ),
];

const mockRecommend = <String, List<Contest>>{
  '공모전': [
    Contest(
      title: '제 1회 일상뒤집기 공모전',
      org: '나무서원',
      posterAsset: '$homeDir/poster_2.png',
      dDay: 12,
      field: '기획/아이디어',
    ),
  ],
  '대회': [
    Contest(
      title: '임베디드 소프트웨어 경진대회',
      org: '산업통상자원부',
      posterAsset: '$homeDir/poster_1.png',
      dDay: 4,
      field: '게임/소프트웨어 | 기획/아이디어',
    ),
    Contest(
      title: '제4회 스마트축산 AI 경진대회',
      org: '농림축산식품부',
      posterAsset: '$homeDir/poster_3.png',
      dDay: 9,
      field: 'AI/데이터',
    ),
  ],
  '해커톤': [
    Contest(
      title: '제 10회 청소년 해커톤',
      org: '한국정보과학교육연합회',
      posterAsset: '$homeDir/poster_4.png',
      dDay: 20,
      field: '소프트웨어',
    ),
  ],
};

const mockPopular = [
  Contest(
    title: '제4회 스마트축산 AI 경진대회',
    org: '농림축산식품부',
    posterAsset: '$homeDir/poster_3.png',
    tags: ['인기', '대회'],
    views: 378,
  ),
  Contest(
    title: '제 1회 일상뒤집기 공모전',
    org: '나무서원',
    posterAsset: '$homeDir/poster_2.png',
    tags: ['인기', '공모전'],
    views: 501,
  ),
];

const mockNew = [
  Contest(
    title: 'SKT 모두의 promp.T 공모전',
    org: 'SKT',
    posterAsset: '$homeDir/poster_5.png',
    tags: ['신규', '공모전'],
    views: 110,
  ),
  Contest(
    title: '2026년 통일부 공공데이터 활용 공모전',
    org: '통일부',
    posterAsset: '$homeDir/poster_6.png',
    tags: ['신규', '공모전'],
    views: 104,
  ),
];
