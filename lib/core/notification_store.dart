import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_state.dart';

/// 로그인하면 서버(GET /notifications, PATCH /notifications/{id}) 사용
const bool useServerNotifications = true;

/// false로 바꾸면 (로그인 안 했을 때) "알림 없음" 화면 미리보기
const bool useMockNotifications = true;

/// 알림 종류 (종류에 따라 아이콘이 달라짐)
enum NoticeType {
  notice, // 📢 이벤트, 점검, 신규 기능
  schedule, // 📅 마감 임박, 접수 시작
  newProgram, // 🏆 새 공모전, 해커톤
  analysis, // 📊 분석 완료, AI 리포트
  badge; // 🏅 배지 획득

  /// 서버 notification_type → 앱 종류
  static NoticeType fromServer(String? v) => switch (v) {
    'deadline' || 'start' => NoticeType.schedule,
    'recommendation' => NoticeType.newProgram,
    'analysis' => NoticeType.analysis,
    'badge' => NoticeType.badge,
    _ => NoticeType.notice, // system 등
  };
}

class AppNotification {
  final String id;
  final NoticeType type;
  final String title;
  final String body;
  final DateTime date;
  final bool pinned; // 서버에는 없음 (임시 데이터용)
  final String? contestId; // 연결된 공모전 (마감/접수 알림)
  bool read;

  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.date,
    this.pinned = false,
    this.contestId,
    this.read = false,
  });

  factory AppNotification.fromJson(Map<String, dynamic> j) {
    final created = DateTime.tryParse('${j['created_at']}')?.toLocal();
    return AppNotification(
      id: '${j['id']}',
      type: NoticeType.fromServer(j['notification_type'] as String?),
      title: (j['title'] as String?)?.trim() ?? '',
      body: (j['message'] as String?)?.trim() ?? '',
      date: created ?? DateTime.now(),
      contestId: j['contest_id'] as String?,
      read: j['is_read'] == true,
    );
  }
}

// ───────── 서버 요청 ─────────
class NotificationApiException implements Exception {
  NotificationApiException(this.statusCode, this.message);
  final int statusCode; // 0 = 네트워크/시간 초과
  final String message;

  @override
  String toString() => 'NotificationApiException($statusCode): $message';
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
    throw NotificationApiException(0, '서버 응답이 늦어요. 잠시 후 다시 시도해 주세요.');
  } catch (e) {
    debugPrint('🌐 ✕ $method $path $e');
    throw NotificationApiException(0, '네트워크 오류가 발생했어요.');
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
  } catch (_) {}
  debugPrint('🌐 ✕ 응답: $text');
  throw NotificationApiException(
    res.statusCode,
    detail ??
        switch (res.statusCode) {
          401 => '로그인이 필요해요.',
          404 => '알림을 찾을 수 없어요.',
          _ => '알림을 불러오지 못했어요.',
        },
  );
}

// ───────── 저장소 ─────────
class NotificationStore extends ChangeNotifier {
  final List<AppNotification> _items = [];
  int _serverUnread = 0; // 서버가 알려준 전체 안 읽은 개수
  bool loading = false;
  String? error;
  String? _loadedFor; // 누구의 알림인지 (계정 바뀌면 다시 불러옴)

  bool get usingServer => useServerNotifications && _session != null;
  String get _owner => usingServer ? (_session?.user.id ?? 'server') : 'local';

  /// 서버 알림은 삭제 API가 없어서 로그인 상태에선 삭제 불가
  bool get canDelete => !usingServer;

  /// 고정 알림이 맨 위, 나머지는 최신순
  List<AppNotification> get items {
    final list = [..._items];
    list.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.date.compareTo(a.date);
    });
    return list;
  }

  int get unreadCount =>
      usingServer ? _serverUnread : _items.where((n) => !n.read).length;

  /// 홈 화면 종 아이콘(on/off)에 사용
  bool get hasUnread => unreadCount > 0;

  /// 알림 불러오기 (홈 들어올 때, 알림 화면 열 때, 당겨서 새로고침)
  Future<void> load({bool force = false}) async {
    if (loading) return;
    if (!force && _loadedFor == _owner) return;
    loading = true;
    // 화면을 그리는 도중에 불려도 에러 안 나게 한 박자 쉬고 시작
    await Future<void>.delayed(Duration.zero);

    if (!usingServer) {
      _items.clear();
      if (useMockNotifications) _items.addAll(_mockNotifications());
      _serverUnread = 0;
      _loadedFor = 'local';
      error = null;
      loading = false;
      notifyListeners();
      return;
    }

    error = null;
    if (_loadedFor != _owner) {
      _items.clear(); // 다른 계정 알림 비우기
      _serverUnread = 0;
    }
    notifyListeners();

    try {
      final data = await _request('GET', '/notifications?limit=100');
      final list = (data is Map ? data['notifications'] : null) as List? ?? [];
      _items
        ..clear()
        ..addAll([
          for (final j in list)
            if (j is Map)
              AppNotification.fromJson(Map<String, dynamic>.from(j)),
        ]);
      final unread = data is Map ? data['unread_count'] : null;
      _serverUnread = unread is int
          ? unread
          : _items.where((n) => !n.read).length;
      _loadedFor = _owner;
    } on NotificationApiException catch (e) {
      error = e.message;
    }

    loading = false;
    notifyListeners();
  }

  Future<void> _patchRead(String id) =>
      _request('PATCH', '/notifications/$id', body: {'is_read': true});

  /// 읽음 처리 (화면 먼저 바꾸고, 서버 실패하면 되돌림)
  Future<bool> markRead(String id) async {
    final i = _items.indexWhere((n) => n.id == id);
    if (i == -1 || _items[i].read) return true;
    final n = _items[i];
    n.read = true;
    if (usingServer) _serverUnread = math.max(0, _serverUnread - 1);
    notifyListeners();

    if (!usingServer) return true;
    try {
      await _patchRead(id);
      return true;
    } on NotificationApiException {
      n.read = false;
      _serverUnread++;
      notifyListeners();
      return false;
    }
  }

  /// 모두 읽음 (서버에 한 번에 처리하는 API가 없어서 하나씩 요청)
  Future<bool> markAllRead() async {
    final targets = _items.where((n) => !n.read).toList();
    if (targets.isEmpty) return true;
    final before = _serverUnread;
    for (final n in targets) {
      n.read = true;
    }
    if (usingServer) _serverUnread = math.max(0, before - targets.length);
    notifyListeners();

    if (!usingServer) return true;
    final results = await Future.wait(
      targets.map((n) async {
        try {
          await _patchRead(n.id);
          return true;
        } on NotificationApiException {
          n.read = false;
          return false;
        }
      }),
    );
    final done = results.where((ok) => ok).length;
    _serverUnread = math.max(0, before - done);
    notifyListeners();
    return done == targets.length;
  }

  /// 삭제 (임시 데이터만. 서버 알림은 삭제 API가 생기면 연결)
  void remove(String id) {
    if (!canDelete) return;
    _items.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  /// 로그아웃할 때 비우기
  void clear() {
    _items.clear();
    _serverUnread = 0;
    _loadedFor = null;
    error = null;
    notifyListeners();
  }
}

final notificationStore = NotificationStore();

String formatNoticeDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.year % 100)}.${two(d.month)}.${two(d.day)}';
}

List<AppNotification> _mockNotifications() => [
  AppNotification(
    id: 'n1',
    type: NoticeType.notice,
    title: '[이벤트] Pokit 첫 활동 기록 이벤트',
    body: '첫 활동을 등록하고 포트폴리오를 시작해 보세요.',
    date: DateTime(2026, 11, 11),
    pinned: true,
  ),
  AppNotification(
    id: 'n2',
    type: NoticeType.schedule,
    title: '저장한 활동의 마감일이 다가와요',
    body: "'2027 AI 해커톤' 접수 마감까지 3일 남았어요.",
    date: DateTime(2026, 12, 11),
    read: true,
  ),
  AppNotification(
    id: 'n3',
    type: NoticeType.newProgram,
    title: '새로운 공모전이 등록되었어요!',
    body: 'AI 분야에 관심 있다면 이번 공모전에 도전해 보세요.',
    date: DateTime(2026, 12, 10, 12),
  ),
  AppNotification(
    id: 'n4',
    type: NoticeType.newProgram,
    title: '새로운 해커톤이 등록되었어요!',
    body: '새로운 개발 기회를 확인해 보세요.',
    date: DateTime(2026, 12, 10, 9),
    read: true,
  ),
  AppNotification(
    id: 'n5',
    type: NoticeType.schedule,
    title: '공모전 접수가 시작되었어요',
    body: '저장해 둔 공모전의 모집이 시작되었어요.',
    date: DateTime(2026, 12, 9),
  ),
  AppNotification(
    id: 'n6',
    type: NoticeType.analysis,
    title: '활동 분석이 완료되었어요',
    body: '나의 활동 분야별 비중과 성장 현황을 확인해 보세요.',
    date: DateTime(2026, 12, 5),
    read: true,
  ),
  AppNotification(
    id: 'n7',
    type: NoticeType.badge,
    title: '새로운 배지를 획득했어요!',
    body: '꾸준히 활동을 기록하고 첫 번째 배지를 획득했어요.',
    date: DateTime(2026, 12, 3),
  ),
  AppNotification(
    id: 'n8',
    type: NoticeType.notice,
    title: '[서비스 점검 안내]',
    body: '원활한 서비스 이용을 위해 점검을 진행할 예정이에요.',
    date: DateTime(2026, 12, 2),
    read: true,
  ),
  AppNotification(
    id: 'n9',
    type: NoticeType.analysis,
    title: '새로운 AI 분석 리포트가 도착했어요',
    body: '분석 결과를 확인해 보세요.',
    date: DateTime(2026, 11, 30),
    read: true,
  ),
  AppNotification(
    id: 'n10',
    type: NoticeType.notice,
    title: 'Pokit 신규 기능 안내',
    body: '새롭게 추가된 기능을 확인해 보세요.',
    date: DateTime(2026, 11, 28),
    read: true,
  ),
];
