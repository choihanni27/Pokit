import 'package:flutter/material.dart';

import '../../core/schedule_store.dart';

const exploreDir = 'assets/images/explore';

class InfoSection {
  const InfoSection(this.title, this.lines);
  final String title;

  /// '## 제목' 으로 시작하면 굵은 소제목, 'http'가 있으면 링크로 표시
  final List<String> lines;
}

class Program {
  Program({
    required this.id,
    required this.title,
    required this.host,
    required this.organizer,
    required this.poster,
    required this.category,
    required this.participation,
    required this.start,
    required this.deadline,
    required this.views,
    required this.description,
    required this.url,
    this.popular = false,
    this.isNew = false,
    this.place = '온라인 제출',
    this.keywords = const [],
    this.info = const [],
    this.notes = const [],
  });

  final String id;
  final String title;
  final String host; // 카드에 보이는 이름
  final String organizer; // 상세의 주최/주관
  final String poster;
  final String category; // 공모전 / 해커톤 / 대회
  final String participation; // 개인 / 팀 / 개인/팀
  final DateTime start; // 접수 시작
  final DateTime deadline; // 접수 마감
  final int views;
  final String description;
  final String url;
  final bool popular;
  final bool isNew;
  final String place;
  final List<String> keywords;
  final List<InfoSection> info;
  final List<String> notes;

  List<String> get tags => [if (popular) '인기', if (isNew) '신규', category];

  int get dDay =>
      dateOnly(deadline).difference(dateOnly(DateTime.now())).inDays;

  bool get closed => dDay < 0;

  /// 2026년 5월 26일 15:00 ~ 6월 15일 23:59
  String get periodText =>
      '${start.year}년 ${start.month}월 ${start.day}일 ${hm(start)} ~ '
      '${deadline.month}월 ${deadline.day}일 ${hm(deadline)}';
}

// ───────── 임시 데이터 ─────────
/// TODO(백엔드): Supabase 공모전 테이블에서 불러오기
final List<Program> mockPrograms = _buildPrograms();

DateTime _day(int offset, [int h = 23, int m = 59]) {
  final t = dateOnly(DateTime.now());
  return DateTime(t.year, t.month, t.day + offset, h, m);
}

List<InfoSection> _basicInfo(String target, String how, String url) => [
  InfoSection('참가대상', [target]),
  InfoSection('접수방법', [how, '홈페이지: $url']),
  InfoSection('문의처', ['- 홈페이지 주소: $url']),
];

List<Program> _buildPrograms() => [
  Program(
    id: 'p1',
    title: '제8회 한국코드페어 SW공모전',
    host: '한국코드페어',
    organizer: '과학기술정보통신부 / 한국지능정보사회진흥원',
    poster: '$exploreDir/poster_1.png',
    category: '공모전',
    participation: '개인/팀',
    start: _day(-20, 15, 0),
    deadline: _day(34),
    views: 378,
    popular: true,
    url: 'https://kcf.or.kr/82',
    keywords: ['개발', 'SW', '소프트웨어', '코딩'],
    description:
        'sw를 활용해 생활 및 환경문제 등 사회현안을 해결하거나 과학 · 기술 발전에 기여할 수 있는 SW작품을 연구하고 개발하는 대한민국 청소년들의 기회의 장입니다.',
    info: const [
      InfoSection('참가대상', [
        '청소년(초·중·고등학생)으로 구성된 3인 이하의\n팀 또는 개인',
        '- 고등부: 고등학교 재학생 혹은 2010년~2008년생',
        '- 중등부: 중학교 재학생 혹은 2013년~2011년생',
        '- 초등부: 초등학교 재학생 혹은 2019년~2014년생',
      ]),
      InfoSection('접수방법', [
        '한국코드페어 홈페이지 온라인 시스템을 통해 접수',
        '홈페이지: https://kcf.or.kr/82',
      ]),
      InfoSection('대회일정', [
        '- 서면심사(6월 중): 선발 210팀 (각 70팀)',
        '- 예선심사(8월 중): 선발 90팀 (각 30팀)',
        '- 본선심사(10월 중): 선발 30팀 (각 10팀)',
      ]),
      InfoSection('시상내역', [
        '## 초등부',
        '- 대상: 과학기술정보통신부장관상 (1점)',
        '- 금상: 과학기술정보통신부장관상 (3점)',
        '- 은상: 한국지능정보사회진흥원장상 (2점)\n   광주광역시장상 (1점)',
        '- 동상: 한국정보과학회장상 (3점)',
        '## 중·고등부',
        '- 대상: 국무총리상 (1점)',
        '- 금상: 과학기술정보통신부장관상 (3점)',
        '- 은상: 한국지능정보사회진흥원장상 (2점)\n   광주광역시장상 (1점)',
        '- 동상: 한국정보과학회장상 (3점)',
      ]),
      InfoSection('문의처', [
        '- 홈페이지 주소: https://kcf.or.kr/82',
        '- 이메일: koreacodefair@gmail.com',
        '- 연락처: 070-5066-1963',
      ]),
    ],
    notes: const [
      '※ 시상 내용은 진행 내용에 따라 변경될 수 있습니다.',
      '※ 국무총리상 수상팀에게는 단체명의 상장 1점을 교부합니다.',
    ],
  ),
  Program(
    id: 'p2',
    title: '제8회 한국코드페어 해커톤',
    host: '한국코드페어',
    organizer: '과학기술정보통신부 / 한국지능정보사회진흥원',
    poster: '$exploreDir/poster_2.png',
    category: '해커톤',
    participation: '팀',
    start: _day(-10, 10, 0),
    deadline: _day(14),
    views: 254,
    url: 'https://kcf.or.kr/82',
    keywords: ['개발', '해커톤', '코딩', 'AI'],
    description: '주어진 문제에 대한 해결 방안을 탐색하고 팀원과 협업하여 SW작품을 기획하고 구현하는 대회입니다.',
    info: _basicInfo(
      '중등부, 고등부 (3인 이하 팀)',
      '한국코드페어 홈페이지에서 온라인 접수',
      'https://kcf.or.kr/82',
    ),
  ),
  Program(
    id: 'p3',
    title: '제5회 2026 대한민국 고등학생 AI·SW 개발 공모전',
    host: 'AI·SW 공모전 사무국',
    organizer: 'AI·SW 공모전 사무국',
    poster: '$exploreDir/poster_3.png',
    category: '공모전',
    participation: '개인/팀',
    start: _day(-30, 9, 0),
    deadline: _day(0),
    views: 189,
    url: 'https://example.com',
    keywords: ['개발', 'AI', 'SW', '소프트웨어'],
    description: '고등학생을 대상으로 AI·SW를 활용한 창의적인 작품을 공모합니다.',
    info: _basicInfo('전국 고등학생 (개인 또는 팀)', '이메일 접수', 'https://example.com'),
  ),
  Program(
    id: 'p4',
    title: '2026 비버챌린지',
    host: '한국비버챌린지',
    organizer: '한국비버챌린지',
    poster: '$exploreDir/poster_4.png',
    category: '대회',
    participation: '개인',
    start: _day(-40, 9, 0),
    deadline: _day(19),
    views: 342,
    popular: true,
    url: 'https://example.com',
    keywords: ['개발', '코딩', '경진대회', '정보과학'],
    description: '다양한 정보과학 문제를 해결하며 컴퓨팅 사고력과 문제해결력을 기르는 국제 챌린지입니다.',
    info: _basicInfo('초·중·고등학생 개인', '홈페이지 온라인 접수', 'https://example.com'),
  ),
  Program(
    id: 'p5',
    title: 'SKT 모두의 promp.T 공모전',
    host: 'SKT',
    organizer: 'SK텔레콤',
    poster: '$exploreDir/poster_5.png',
    category: '공모전',
    participation: '개인',
    start: _day(-3, 10, 0),
    deadline: _day(25),
    views: 110,
    isNew: true,
    url: 'https://example.com',
    keywords: ['AI', '프롬프트', '아이디어'],
    description: '일상을 바꾸는 한 줄, 일하는 방식과 일상생활을 바꾸는 프롬프트를 공모합니다.',
    info: _basicInfo('누구나 (개인)', '홈페이지 온라인 접수', 'https://example.com'),
  ),
  Program(
    id: 'p6',
    title: '제 1회 일상뒤집기 AI 어플 아이디어 공모전',
    host: '나무서원',
    organizer: '나무서원',
    poster: '$exploreDir/poster_6.png',
    category: '공모전',
    participation: '개인/팀',
    start: _day(-7, 9, 0),
    deadline: _day(40),
    views: 501,
    popular: true,
    url: 'https://example.com',
    keywords: ['AI', '앱', '아이디어', '개발', '웹앱 구현'],
    description: '일상을 뒤집을 AI 어플 아이디어를 기다립니다.',
    info: _basicInfo('청소년 누구나 (개인 또는 팀)', '홈페이지 온라인 접수', 'https://example.com'),
  ),
];

/// TODO(백엔드): RECOMMEND 결과로 교체
List<Program> get recommendPrograms => [
  for (final id in ['p5', 'p6', 'p1'])
    mockPrograms.firstWhere((p) => p.id == id),
];

List<Program> get popularPrograms =>
    mockPrograms.where((p) => !p.closed).toList()
      ..sort((a, b) => b.views.compareTo(a.views));

/// 검색 (마감된 활동 제외)
List<Program> searchPrograms(String query) {
  final k = query.trim().toLowerCase();
  return mockPrograms.where((p) {
    if (p.closed) return false;
    if (k.isEmpty) return true;
    return p.title.toLowerCase().contains(k) ||
        p.host.toLowerCase().contains(k) ||
        p.category.contains(k) ||
        p.keywords.any((w) => w.toLowerCase().contains(k));
  }).toList();
}

// ───────── 인기 검색어 (순위, 단어, 변동: +상승 / -하락 / 0) ─────────
/// TODO(백엔드): 인기 검색어 집계
const popularKeywords = [
  (1, '웹앱 구현', 3),
  (2, '개발', 2),
  (3, '소프트웨어', 0),
  (4, '공모전', 2),
  (5, '코딩', 0),
  (6, '프론트엔드', 0),
  (7, '해커톤', -1),
  (8, '경진대회', 0),
  (9, 'AI', 0),
  (10, '아이디어', 0),
];

// ───────── 찜 / 최근 검색어 ─────────
class ExploreStore extends ChangeNotifier {
  final List<String> recent = ['개발', '백엔드', '프론트엔드', '풀스택'];
  final Set<String> _liked = {};

  void addRecent(String q) {
    recent.remove(q);
    recent.insert(0, q);
    if (recent.length > 10) recent.removeLast();
    notifyListeners();
  }

  void removeRecent(String q) {
    recent.remove(q);
    notifyListeners();
  }

  void clearRecent() {
    recent.clear();
    notifyListeners();
  }

  bool isLiked(String id) => _liked.contains(id);

  /// TODO: BOOKMARK-01 연동
  void toggleLike(String id) {
    if (!_liked.remove(id)) _liked.add(id);
    notifyListeners();
  }
}

final exploreStore = ExploreStore();

/// 태그 색 (배경, 글씨)
(Color, Color) exploreTagColors(String tag) => switch (tag) {
  '인기' => (const Color(0xFFFFE8EC), const Color(0xFFFF4D6A)),
  '신규' => (const Color(0xFFE3F1FF), const Color(0xFF038AFE)),
  '대회' => (const Color(0xFFF0EAFF), const Color(0xFF8B6CF6)),
  '공모전' => (const Color(0xFFE3F8E9), const Color(0xFF1FB45A)),
  '해커톤' => (const Color(0xFFFFF5D6), const Color(0xFFE0A100)),
  _ => (const Color(0xFFF2F4F7), const Color(0xFF8F8F9B)),
};
