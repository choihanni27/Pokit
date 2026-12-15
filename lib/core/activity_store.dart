import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_state.dart';

const _dir = 'assets/images/onboarding_icons';

/// 로그인하면 서버(GET/POST/PATCH/DELETE /activities)에 저장
const bool useServerActivities = true;

/// 서버에 해시태그·첨부파일·링크 여러 개 칸이 생기면 true
const bool activityExtrasSupported = false;

/// false로 바꾸면 (로그인 안 했을 때) 활동이 없는 상태를 볼 수 있어요
const bool useMockActivities = true;

/// 활동 카테고리 (순서 = 기록 화면 칩 순서)
enum ActivityCategory {
  project('프로젝트', '프로젝트', '$_dir/Hackathon_icon.png', Icons.laptop_mac_rounded),
  award(
    '수상내역',
    '수상',
    '$_dir/External-Competitions_icon.png',
    Icons.emoji_events_rounded,
  ),
  activity(
    '대외활동',
    '대외활동',
    '$_dir/Extracurricular-Activities_icon.png',
    Icons.groups_rounded,
  ),
  certificate(
    '자격증',
    '자격증',
    '$_dir/Certification_icon.png',
    Icons.verified_rounded,
  );

  const ActivityCategory(
    this.label,
    this.serverName,
    this.iconAsset,
    this.fallbackIcon,
  );
  final String label; // 화면에 보이는 이름
  final String serverName; // 서버 category 값
  final String iconAsset;
  final IconData fallbackIcon;

  /// 서버 값 → 카테고리 (서버 변경 전 데이터 '공모전/해커톤/기타'는 프로젝트로)
  static ActivityCategory fromServer(String? v) => switch (v) {
    '수상' || '수상내역' => ActivityCategory.award,
    '대외활동' => ActivityCategory.activity,
    '자격증' => ActivityCategory.certificate,
    _ => ActivityCategory.project,
  };
}

class AttachedFile {
  const AttachedFile({required this.name, required this.size, this.path});
  final String name;
  final int size; // byte
  final String? path;

  String get ext =>
      name.contains('.') ? name.split('.').last.toUpperCase() : 'FILE';
  bool get isImage =>
      const ['JPG', 'JPEG', 'PNG', 'GIF', 'HEIC', 'WEBP'].contains(ext);
  String get sizeText => size >= 1024 * 1024
      ? '${(size / 1024 / 1024).toStringAsFixed(2)} MB'
      : '${(size / 1024).round()} KB';
}

class Activity {
  Activity({
    required this.id,
    required this.title,
    required this.category,
    required this.inProgress,
    required this.start,
    required this.end,
    this.tags = const [],
    this.description = '',
    this.files = const [],
    this.links = const [],
  });

  final String id;
  final String title;
  final ActivityCategory category;
  final bool inProgress;
  final DateTime start;
  final DateTime end; // 진행 중이면 의미 없음
  final List<String> tags;
  final String description;
  final List<AttachedFile> files;
  final List<String> links;

  /// 정렬 기준 날짜: 진행 중이면 오늘, 완료면 종료일
  DateTime get sortDate => inProgress ? DateTime.now() : end;

  /// 서버 응답 → Activity (end_date가 null이면 진행 중)
  factory Activity.fromJson(Map<String, dynamic> j) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start =
        _parseDay(j['start_date']) ?? _parseDay(j['created_at']) ?? today;
    final end = _parseDay(j['end_date']);
    final link = (j['link'] as String?)?.trim() ?? '';
    return Activity(
      id: '${j['id']}',
      title: (j['title'] as String?)?.trim() ?? '',
      category: ActivityCategory.fromServer(j['category'] as String?),
      inProgress: end == null,
      start: start,
      end: end ?? start,
      description: (j['description'] as String?) ?? '',
      links: link.isEmpty ? const [] : [link],
    );
  }

  /// Activity → 서버 요청 본문 (등록·수정 공통)
  Map<String, dynamic> toServerJson() => {
    'category': category.serverName,
    'title': title,
    'description': description,
    'start_date': _ymd(start),
    'end_date': inProgress ? null : _ymd(end),
    'link': links.isEmpty ? null : links.first, // 서버는 링크 1개만
  };
}

DateTime? _parseDay(dynamic v) {
  if (v is! String) return null;
  final d = DateTime.tryParse(v)?.toLocal();
  return d == null ? null : DateTime(d.year, d.month, d.day);
}

// ───────── 날짜 표시 ─────────
String _two(int n) => n.toString().padLeft(2, '0');

/// 서버 날짜 형식 2026-04-10
String _ymd(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// 2026.04.10
String formatDate(DateTime d) => '${d.year}.${_two(d.month)}.${_two(d.day)}';

/// 26.04.10(금)
String formatShortDate(DateTime d) {
  const w = ['월', '화', '수', '목', '금', '토', '일'];
  return '${_two(d.year % 100)}.${_two(d.month)}.${_two(d.day)}(${w[d.weekday - 1]})';
}

/// 활동 목록용: 2026.04.10 ~ 04.12 / 진행 중이면 2026.04.10 ~
String periodText(Activity a) {
  if (a.inProgress) return '${formatDate(a.start)} ~';
  final endText = a.start.year == a.end.year
      ? '${_two(a.end.month)}.${_two(a.end.day)}'
      : formatDate(a.end);
  return '${formatDate(a.start)} ~ $endText';
}

/// 홈 최근 활동용: 진행 중 "2026.03.20 ~", 완료 "~ 2026.04.12"
String homePeriodText(Activity a) =>
    a.inProgress ? '${formatDate(a.start)} ~' : '~ ${formatDate(a.end)}';

// ───────── 서버 요청 ─────────
class ActivityApiException implements Exception {
  ActivityApiException(this.statusCode, this.message);
  final int statusCode; // 0 = 네트워크/시간 초과
  final String message;

  @override
  String toString() => 'ActivityApiException($statusCode): $message';
}

const _timeout = Duration(seconds: 60);

String get _baseUrl {
  String? v;
  try {
    v = dotenv.env['API_BASE_URL'];
  } catch (_) {}
  v = v?.trim();
  final base = (v == null || v.isEmpty)
      ? 'https://pokit-backend.onrender.com'
      : v;
  return base.endsWith('/') ? base.substring(0, base.length - 1) : base;
}

Session? get _session =>
    supabaseReady ? Supabase.instance.client.auth.currentSession : null;

Future<dynamic> _request(
  String method,
  String path, {
  Map<String, dynamic>? body,
}) async {
  final token = _session?.accessToken;
  final req = http.Request(method, Uri.parse('$_baseUrl$path'))
    ..headers.addAll({
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    });
  if (body != null) req.body = jsonEncode(body);

  debugPrint('🌐 → $method $path');
  final sw = Stopwatch()..start();
  http.Response res;
  try {
    res = await http.Response.fromStream(await req.send().timeout(_timeout));
  } on TimeoutException {
    debugPrint('🌐 ✕ $method $path 시간 초과');
    throw ActivityApiException(0, '서버 응답이 늦어요. 잠시 후 다시 시도해 주세요.');
  } catch (e) {
    debugPrint('🌐 ✕ $method $path $e');
    throw ActivityApiException(0, '네트워크 오류가 발생했어요.');
  }

  final text = utf8.decode(res.bodyBytes); // 한글 깨짐 방지
  debugPrint(
    '🌐 ← $method $path ${res.statusCode} (${sw.elapsedMilliseconds}ms)',
  );

  if (res.statusCode >= 200 && res.statusCode < 300) {
    return text.isEmpty ? null : jsonDecode(text);
  }

  String? detail;
  try {
    final j = jsonDecode(text);
    if (j is Map && j['detail'] is String) detail = j['detail'] as String;
    if (j is Map && j['detail'] is List) detail = '입력값을 확인해 주세요.';
  } catch (_) {}
  debugPrint('🌐 ✕ 응답: $text');
  throw ActivityApiException(
    res.statusCode,
    detail ??
        switch (res.statusCode) {
          401 => '로그인이 필요해요.',
          404 => '활동을 찾을 수 없어요.',
          _ => '요청을 처리하지 못했어요.',
        },
  );
}

// ───────── 저장소 ─────────
class ActivityStore extends ChangeNotifier {
  final List<Activity> _items = [];
  bool loading = false;
  String? error;
  String? _loadedFor; // 누구의 활동을 불러왔는지 (계정 바뀌면 다시 불러옴)

  /// 지금 서버에 저장하는지 (로그인 상태)
  bool get usingServer => useServerActivities && _session != null;

  String get _owner => usingServer ? (_session?.user.id ?? 'server') : 'local';

  bool get isEmpty => _items.isEmpty;

  /// 활동 불러오기 (활동 탭이 만들어질 때 = 홈 들어올 때)
  Future<void> load({bool force = false}) async {
    if (loading) return;
    if (!force && _loadedFor == _owner) return;

    if (!usingServer) {
      _items.clear();
      if (useMockActivities) _items.addAll(_mockActivities());
      _loadedFor = 'local';
      error = null;
      notifyListeners();
      return;
    }

    loading = true;
    error = null;
    if (_loadedFor != _owner) _items.clear(); // 다른 계정 데이터 비우기
    notifyListeners();

    try {
      final data = await _request('GET', '/activities/me');
      final list = (data is Map ? data['activities'] : null) as List? ?? [];
      _items
        ..clear()
        ..addAll([
          for (final j in list)
            if (j is Map) Activity.fromJson(Map<String, dynamic>.from(j)),
        ]);
      _loadedFor = _owner;
    } on ActivityApiException catch (e) {
      error = e.message;
    }

    loading = false;
    notifyListeners();
  }

  /// 등록 (ACTIVITY-02)
  Future<void> add(Activity a) async {
    if (!usingServer) {
      _items.add(a);
      notifyListeners();
      return;
    }
    final data = await _request('POST', '/activities', body: a.toServerJson());
    final saved = data is Map ? data['activity'] : null;
    _items.add(
      saved is Map ? Activity.fromJson(Map<String, dynamic>.from(saved)) : a,
    );
    notifyListeners();
  }

  /// 수정 (ACTIVITY-06)
  Future<void> update(Activity a) async {
    var result = a;
    if (usingServer) {
      final data = await _request(
        'PATCH',
        '/activities/${a.id}',
        body: a.toServerJson(),
      );
      final saved = data is Map ? data['activity'] : null;
      if (saved is Map) {
        result = Activity.fromJson(Map<String, dynamic>.from(saved));
      }
    }
    final i = _items.indexWhere((x) => x.id == a.id);
    if (i >= 0) _items[i] = result;
    notifyListeners();
  }

  /// 삭제 (ACTIVITY-07)
  Future<void> remove(String id) async {
    if (usingServer) await _request('DELETE', '/activities/$id');
    _items.removeWhere((a) => a.id == id);
    notifyListeners();
  }

  /// 로그아웃할 때 비우기 (선택)
  void clear() {
    _items.clear();
    _loadedFor = null;
    error = null;
    notifyListeners();
  }

  List<Activity> sorted({bool newestFirst = true, ActivityCategory? category}) {
    final list = _items
        .where((a) => category == null || a.category == category)
        .toList();
    list.sort(
      (a, b) => newestFirst
          ? b.sortDate.compareTo(a.sortDate)
          : a.sortDate.compareTo(b.sortDate),
    );
    return list;
  }

  /// 홈 "최근 활동": 등록 순서와 상관없이 날짜가 최근인 순
  List<Activity> recent({int limit = 5}) => sorted().take(limit).toList();
}

final activityStore = ActivityStore();

List<Activity> _mockActivities() => [
  Activity(
    id: 'm1',
    title: 'ITQ 엑셀 자격증',
    category: ActivityCategory.certificate,
    inProgress: false,
    start: DateTime(2026, 3, 2),
    end: DateTime(2026, 3, 2),
    tags: ['자격증', '엑셀'],
  ),
  Activity(
    id: 'm2',
    title: '개인 포트폴리오 웹사이트',
    category: ActivityCategory.project,
    inProgress: true,
    start: DateTime(2026, 3, 20),
    end: DateTime(2026, 6, 30),
    tags: ['HTML', 'CSS', 'JavaScript'],
  ),
  Activity(
    id: 'm3',
    title: '제 10회 STAC 공모전 수상',
    category: ActivityCategory.award,
    inProgress: false,
    start: DateTime(2026, 4, 1),
    end: DateTime(2026, 4, 12),
    tags: ['AI', 'Gemini_API', '기획'],
  ),
  Activity(
    id: 'm4',
    title: 'ITQ 파워포인트 자격증',
    category: ActivityCategory.certificate,
    inProgress: false,
    start: DateTime(2026, 2, 10),
    end: DateTime(2026, 2, 10),
    tags: ['자격증'],
  ),
  Activity(
    id: 'm5',
    title: '제 10회 STAC 해커톤',
    category: ActivityCategory.activity,
    inProgress: false,
    start: DateTime(2025, 11, 8),
    end: DateTime(2025, 11, 9),
    tags: ['AI', 'Gemini_API', '기획'],
  ),
];
