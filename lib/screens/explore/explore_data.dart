import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/schedule_store.dart';

const exploreDir = 'assets/images/explore';

/// false로 바꾸면 임시 데이터(mockPrograms)로 표시
const bool useServerContests = true;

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
    this.hasTime = true,
    this.startKnown = true,
    this.deadlineKnown = true,
    this.status,
  });

  final String id;
  final String title;
  final String host; // 카드에 보이는 이름
  final String organizer; // 상세의 주최/주관
  final String poster; // asset 경로 또는 http 이미지 주소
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

  /// 서버 날짜는 시간이 없어서 false
  final bool hasTime;
  final bool startKnown;
  final bool deadlineKnown;

  /// 서버 모집 상태: open / closing_soon / closes_today / upcoming / closed / unknown
  final String? status;

  /// 서버 공고인지 (서버 id는 UUID)
  bool get fromServer => id.contains('-');

  List<String> get tags => [if (popular) '인기', if (isNew) '신규', category];

  int get dDay =>
      dateOnly(deadline).difference(dateOnly(DateTime.now())).inDays;

  bool get closed => status == 'closed' || (deadlineKnown && dDay < 0);

  String _ymd(DateTime d) => '${d.year}년 ${d.month}월 ${d.day}일';

  /// 2026년 5월 26일 15:00 ~ 6월 15일 23:59 (서버 데이터는 날짜만)
  String get periodText {
    if (!deadlineKnown) {
      return startKnown ? '${_ymd(start)} ~ 마감일 미정' : '마감일 미정';
    }
    final end = hasTime
        ? '${deadline.month}월 ${deadline.day}일 ${hm(deadline)}'
        : '${deadline.month}월 ${deadline.day}일';
    if (!startKnown) return '~ ${deadline.year}년 ${end}까지';
    final s = hasTime ? '${_ymd(start)} ${hm(start)}' : _ymd(start);
    return '$s ~ $end';
  }

  /// 서버 응답(목록/상세/북마크 공통) → Program
  factory Program.fromJson(Map<String, dynamic> j) {
    final title = (j['title'] as String?)?.trim() ?? '';
    final organizer = (j['organizer'] as String?)?.trim() ?? '';
    final startDay = _parseDay(j['application_start']);
    final endDay = _parseDay(j['application_deadline']);
    final url = (j['source_url'] as String?)?.trim() ?? '';
    final today = dateOnly(DateTime.now());
    final deadline = endDay == null
        ? DateTime(today.year + 1, today.month, today.day, 23, 59)
        : DateTime(endDay.year, endDay.month, endDay.day, 23, 59);

    return Program(
      id: '${j['id']}',
      title: title,
      host: organizer.isEmpty ? '주최 정보 없음' : organizer,
      organizer: organizer.isEmpty ? '-' : organizer,
      poster: (j['poster_url'] as String?) ?? '',
      category: _displayCategory(j['category'] as String?, title),
      participation: '개인/팀',
      start: startDay ?? today,
      deadline: deadline,
      views: 0,
      description: (j['description'] as String?)?.trim() ?? '',
      url: url,
      hasTime: false,
      startKnown: startDay != null,
      deadlineKnown: endDay != null,
      status: j['recruitment_status'] as String?,
      info: _infoFrom(j, url),
    );
  }
}

DateTime? _parseDay(dynamic v) => v is String ? DateTime.tryParse(v) : null;

/// 서버 분류가 '기타' 등이면 제목으로 추정 (탭/태그용)
String _displayCategory(String? raw, String title) {
  const known = ['공모전', '해커톤', '대회'];
  if (raw != null && known.contains(raw)) return raw;
  if (title.contains('해커톤')) return '해커톤';
  if (title.contains('대회') || title.contains('경진') || title.contains('챌린지')) {
    return '대회';
  }
  return '공모전';
}

/// 서버 상세 필드 → 핵심정보 섹션
List<InfoSection> _infoFrom(Map<String, dynamic> j, String url) {
  final sections = <InfoSection>[];
  void add(String title, dynamic value) {
    if (value is! String || value.trim().isEmpty) return;
    final lines = value
        .split('\n')
        .map((l) => l.trimRight())
        .where((l) => l.trim().isNotEmpty)
        .toList();
    if (lines.isNotEmpty) sections.add(InfoSection(title, lines));
  }

  add('참가대상', j['target_audience']);
  add('접수방법', j['application_method']);
  add('대회일정', j['competition_schedule']);
  add('시상내역', j['awards']);
  add('문의처', j['contact']);
  // 상세 응답일 때만 공식 링크 섹션 추가 (목록 응답엔 상세 필드가 없음)
  if (url.isNotEmpty && j.containsKey('contact')) {
    sections.add(InfoSection('공식 공고', ['- $url']));
  }
  return sections;
}

// ───────── 서버 API ─────────
class ContestApi {
  static List<Program> _parseList(dynamic data) {
    final list = (data is Map ? data['contests'] : null) as List? ?? [];
    return [
      for (final c in list) Program.fromJson(Map<String, dynamic>.from(c)),
    ];
  }

  /// 승인 공모전 목록 (q는 제목 검색)
  static Future<List<Program>> list({
    String? q,
    String sort = 'deadline',
    int limit = 100,
  }) async {
    final keyword = q?.replaceAll('*', '').trim();
    final data = await api.get(
      '/contest',
      query: {
        if (keyword != null && keyword.isNotEmpty) 'q': keyword,
        'sort': sort,
        'limit': limit,
      },
    );
    return _parseList(data);
  }

  /// 내 맞춤 추천 (로그인 필요)
  static Future<List<Program>> recommendations({int limit = 10}) async {
    final data = await api.get(
      '/contest/recommendations',
      query: {'limit': limit},
    );
    return _parseList(data);
  }

  /// 공모전 상세 (RECOMMEND-02)
  static Future<Program> detail(String id) async {
    final data = await api.get('/contest/$id');
    return Program.fromJson(Map<String, dynamic>.from(data['contest']));
  }

  /// 인기 검색어 (최근 7일)
  static Future<List<String>> trends({int limit = 10}) async {
    final data = await api.get(
      '/contest/search-trends',
      query: {'limit': limit},
    );
    final list = (data is Map ? data['keywords'] : null) as List? ?? [];
    return [
      for (final k in list)
        if (k is Map && k['keyword'] is String) k['keyword'] as String,
    ];
  }

  /// 내 북마크 목록 (BOOKMARK-02) → (공고 id들, 공고 카드들)
  static Future<(Set<String>, List<Program>)> bookmarks({
    int limit = 100,
  }) async {
    final data = await api.get('/bookmarks', query: {'limit': limit});
    final rows = (data is Map ? data['bookmarks'] : null) as List? ?? [];
    final ids = <String>{};
    final programs = <Program>[];
    for (final r in rows) {
      if (r is! Map) continue;
      ids.add('${r['contest_id']}');
      final c = r['contest'];
      if (c is Map)
        programs.add(Program.fromJson(Map<String, dynamic>.from(c)));
    }
    return (ids, programs);
  }

  /// 북마크 추가(PUT) / 해제(DELETE) (BOOKMARK-01)
  static Future<void> setBookmark(String contestId, bool on) async {
    final token = supabaseReady
        ? Supabase.instance.client.auth.currentSession?.accessToken
        : null;
    if (token == null) throw Exception('로그인이 필요해요.');

    String? base;
    try {
      base = dotenv.env['API_BASE_URL']?.trim();
    } catch (_) {}
    if (base == null || base.isEmpty)
      base = 'https://pokit-backend.onrender.com';
    if (base.endsWith('/')) base = base.substring(0, base.length - 1);

    final uri = Uri.parse('$base/bookmarks/$contestId');
    final headers = {
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
    debugPrint('🌐 → ${on ? 'PUT' : 'DELETE'} /bookmarks/$contestId');
    final res = on
        ? await http
              .put(uri, headers: headers)
              .timeout(const Duration(seconds: 30))
        : await http
              .delete(uri, headers: headers)
              .timeout(const Duration(seconds: 30));
    debugPrint('🌐 ← ${res.statusCode} /bookmarks/$contestId');
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('북마크 저장 실패 (${res.statusCode})');
    }
  }
}

// ───────── 임시 데이터 (useServerContests = false일 때) ─────────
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

// ───────── 화면에서 쓰는 목록 ─────────
List<Program> get _openServer =>
    exploreStore.all.where((p) => !p.closed).toList();

/// 맞춤 추천 (서버 추천 → 없으면 모집 중 공고)
List<Program> get recommendPrograms {
  if (!useServerContests) {
    return [
      for (final id in ['p5', 'p6', 'p1'])
        mockPrograms.firstWhere((p) => p.id == id),
    ];
  }
  final r = exploreStore.recommended.where((p) => !p.closed).toList();
  if (r.isNotEmpty) return r;
  return _openServer.take(6).toList();
}

/// 지금 인기있는 활동 (서버에 조회수가 없어서 마감 임박순)
List<Program> get popularPrograms {
  if (!useServerContests) {
    return mockPrograms.where((p) => !p.closed).toList()
      ..sort((a, b) => b.views.compareTo(a.views));
  }
  return _openServer..sort((a, b) => a.deadline.compareTo(b.deadline));
}

/// 임시 데이터 검색 (마감된 활동 제외)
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

/// 화면에 보여줄 인기 검색어 (서버는 순위 변동을 안 줘서 0)
List<(int, String, int)> get keywordRanking {
  if (!useServerContests) return popularKeywords;
  return [
    for (var i = 0; i < exploreStore.trends.length; i++)
      (i + 1, exploreStore.trends[i], 0),
  ];
}

// ───────── 서버 데이터 / 찜 / 최근 검색어 ─────────
class ExploreStore extends ChangeNotifier {
  final List<String> recent = ['개발', '백엔드', '프론트엔드', '풀스택'];
  final Set<String> _liked = {};

  // 서버 데이터
  List<Program> all = [];
  List<Program> recommended = [];
  List<Program> bookmarks = []; // 찜한 공고 (보관함 화면용, BOOKMARK-02)
  List<String> trends = [];
  bool loading = false;
  bool loaded = false;
  String? error;

  /// 탐색 첫 화면 데이터 불러오기
  Future<void> load({bool force = false}) async {
    if (!useServerContests) return;
    if (loading || (loaded && !force)) return;
    loading = true;
    error = null;
    notifyListeners();

    try {
      all = await ContestApi.list(limit: 50);
      loaded = true;
    } catch (e) {
      error = e is ApiException ? e.message : '공고를 불러오지 못했어요.';
    }
    try {
      trends = await ContestApi.trends();
    } catch (e) {
      debugPrint('🧪 인기 검색어 실패: $e');
    }
    if (api.isLoggedIn) {
      await loadBookmarks();
      try {
        recommended = await ContestApi.recommendations();
      } catch (e) {
        debugPrint('🧪 추천 실패: $e');
      }
    } else {
      // 로그아웃 상태: 이전 계정 찜 비우기
      _liked.clear();
      bookmarks = [];
    }

    loading = false;
    notifyListeners();
  }

  /// 서버 찜 목록 불러오기
  Future<void> loadBookmarks() async {
    try {
      final (ids, programs) = await ContestApi.bookmarks();
      _liked
        ..clear()
        ..addAll(ids);
      bookmarks = programs;
      debugPrint('🧪 찜 ${ids.length}개 불러옴');
    } catch (e) {
      debugPrint('🧪 찜 불러오기 실패: $e');
    }
    notifyListeners();
  }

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

  /// 찜 토글 (BOOKMARK-01)
  /// 화면은 바로 바꾸고, 서버 저장이 실패하면 되돌림
  Future<void> toggleLike(String id) async {
    final wasLiked = _liked.contains(id);
    wasLiked ? _liked.remove(id) : _liked.add(id);
    notifyListeners();

    // 임시 공고(p1~p6)나 로그인 안 했을 때는 앱 안에서만
    final serverId = id.contains('-');
    if (!useServerContests || !api.isLoggedIn || !serverId) return;

    try {
      await ContestApi.setBookmark(id, !wasLiked);
      // 보관함 목록도 맞춰 두기
      if (wasLiked) {
        bookmarks.removeWhere((p) => p.id == id);
      } else {
        final p =
            all.where((x) => x.id == id).firstOrNull ??
            recommended.where((x) => x.id == id).firstOrNull;
        if (p != null && !bookmarks.any((b) => b.id == id)) {
          bookmarks.insert(0, p);
        }
      }
    } catch (e) {
      debugPrint('🧪 찜 저장 실패: $e');
      wasLiked ? _liked.add(id) : _liked.remove(id); // 되돌리기
    }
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
