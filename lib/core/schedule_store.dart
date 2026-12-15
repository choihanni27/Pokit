import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_state.dart';

/// 로그인 안 했을 때 임시 일정 보여줄지 (false면 빈 달력)
const bool useMockSchedules = true;

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String pad2(int n) => n.toString().padLeft(2, '0');

/// 23:59
String hm(DateTime d) => '${pad2(d.hour)}:${pad2(d.minute)}';

/// 2026. 10. 20.
String dotDate(DateTime d) => '${d.year}. ${d.month}. ${d.day}.';

/// 오전 11:00
String amPm(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${d.hour < 12 ? '오전' : '오후'} $h:${pad2(d.minute)}';
}

/// DateTime.weekday(월=1 ~ 일=7) → 한글
const weekdayKo = ['월', '화', '수', '목', '금', '토', '일'];
String weekdayOf(DateTime d) => weekdayKo[d.weekday - 1];

/// 서버 날짜 형식 2026-04-10
String _ymd(DateTime d) => '${d.year}-${pad2(d.month)}-${pad2(d.day)}';

DateTime? _parseDay(dynamic v) {
  if (v is! String) return null;
  final d = DateTime.tryParse(v);
  return d == null ? null : DateTime(d.year, d.month, d.day);
}

class Schedule {
  Schedule({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    this.programId,
    this.category,
    this.allDay = false,
    this.place = '',
    this.memo = '',
    this.alarm = '없음',
    this.note,
  });

  final String id;
  final String title;
  final DateTime start;
  final DateTime end;
  final String? programId; // 공모전에서 추가한 일정이면 그 공모전 id
  final String? category;
  final bool allDay;
  final String place;
  final String memo;
  final String alarm;
  final String? note; // 직접 지정한 부제 (예: 23:59 마감)

  String get subtitle {
    if (note != null && note!.isNotEmpty) return note!;
    final sameDay = dateOnly(start) == dateOnly(end);
    if (allDay) {
      return sameDay
          ? '하루 종일'
          : '${start.month}.${start.day} ~ ${end.month}.${end.day}';
    }
    if (sameDay) return '${hm(start)} ~ ${hm(end)}';
    return '${start.month}.${start.day} ${hm(start)} ~ '
        '${end.month}.${end.day} ${hm(end)}';
  }

  /// 서버 응답 → Schedule (서버는 날짜만 있어서 하루 종일 일정)
  factory Schedule.fromJson(Map<String, dynamic> j) {
    final start = _parseDay(j['start_date']) ?? dateOnly(DateTime.now());
    final end = _parseDay(j['end_date']) ?? start;
    final cid = j['contest_id'];
    return Schedule(
      id: '${j['id']}',
      title: (j['title'] as String?)?.trim() ?? '',
      start: start,
      end: end,
      programId: cid == null ? null : '$cid',
      allDay: true,
      memo: (j['memo'] as String?)?.trim() ?? '',
    );
  }

  /// Schedule → 서버 요청 본문
  Map<String, dynamic> toServerJson() {
    final s = dateOnly(start);
    final e = dateOnly(end).isBefore(s) ? s : dateOnly(end);
    return {
      'title': title,
      'start_date': _ymd(s),
      'end_date': _ymd(e),
      // 서버 공고(UUID)만 연결 가능 (임시 공고 p1~p6은 연결 안 함)
      if (programId != null && programId!.contains('-'))
        'contest_id': programId,
      if (memo.trim().isNotEmpty) 'memo': memo.trim(),
    };
  }

  /// 서버가 준 id로 바꾼 복사본 (시간 정보는 이번 실행 동안 유지)
  Schedule withId(String newId) => Schedule(
    id: newId,
    title: title,
    start: start,
    end: end,
    programId: programId,
    category: category,
    allDay: allDay,
    place: place,
    memo: memo,
    alarm: alarm,
    note: note,
  );
}

// ───────── 서버 요청 ─────────
class ScheduleApiException implements Exception {
  ScheduleApiException(this.statusCode, this.message);
  final int statusCode;
  final String message;

  @override
  String toString() => 'ScheduleApiException($statusCode): $message';
}

Session? get _session =>
    supabaseReady ? Supabase.instance.client.auth.currentSession : null;

String get _baseUrl {
  String? v;
  try {
    v = dotenv.env['API_BASE_URL']?.trim();
  } catch (_) {}
  final base = (v == null || v.isEmpty)
      ? 'https://pokit-backend.onrender.com'
      : v;
  return base.endsWith('/') ? base.substring(0, base.length - 1) : base;
}

Future<dynamic> _request(
  String method,
  String path, {
  Map<String, String>? query,
  Map<String, dynamic>? body,
}) async {
  final token = _session?.accessToken;
  final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
  final req = http.Request(method, uri)
    ..headers.addAll({
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    });
  if (body != null) req.body = jsonEncode(body);

  debugPrint('🌐 → $method $path');
  http.Response res;
  try {
    res = await http.Response.fromStream(
      await req.send().timeout(const Duration(seconds: 60)),
    );
  } on TimeoutException {
    throw ScheduleApiException(0, '서버 응답이 늦어요. 잠시 후 다시 시도해 주세요.');
  } catch (_) {
    throw ScheduleApiException(0, '네트워크 오류가 발생했어요.');
  }

  final text = utf8.decode(res.bodyBytes);
  debugPrint('🌐 ← $method $path ${res.statusCode}');
  if (res.statusCode >= 200 && res.statusCode < 300) {
    return text.isEmpty ? null : jsonDecode(text);
  }

  String? detail;
  try {
    final j = jsonDecode(text);
    if (j is Map && j['detail'] is String) detail = j['detail'] as String;
  } catch (_) {}
  debugPrint('🌐 ✕ 응답: $text');
  throw ScheduleApiException(res.statusCode, detail ?? '일정을 처리하지 못했어요.');
}

// ───────── 저장소 (CALENDAR-01) ─────────
/// TODO: 기기 캘린더 연동 (device_event_id)
class ScheduleStore extends ChangeNotifier {
  final List<Schedule> _items = [];
  bool loading = false;
  String? error;
  String? _loadedFor; // 누구의 일정을 불러왔는지
  DateTime? _from; // 서버에서 불러온 범위
  DateTime? _to;

  bool get usingServer => _session != null;
  String get _owner => usingServer ? _session!.user.id : 'local';

  /// 일정 불러오기 (지난 6개월 ~ 앞으로 12개월)
  Future<void> load({bool force = false}) async {
    if (loading) return;
    if (!force && _loadedFor == _owner) return;

    if (!usingServer) {
      _items.clear();
      if (useMockSchedules) _items.addAll(_mock());
      _loadedFor = 'local';
      _from = null;
      _to = null;
      error = null;
      notifyListeners();
      return;
    }

    final t = dateOnly(DateTime.now());
    final from = DateTime(t.year, t.month - 6, 1);
    final to = DateTime(t.year, t.month + 13, 0);

    loading = true;
    error = null;
    if (_loadedFor != _owner) _items.clear(); // 다른 계정 일정 비우기
    notifyListeners();

    try {
      final list = await _fetch(from, to);
      _items
        ..clear()
        ..addAll(list);
      _from = from;
      _to = to;
      _loadedFor = _owner;
    } on ScheduleApiException catch (e) {
      error = e.message;
    }

    loading = false;
    notifyListeners();
  }

  /// 불러온 범위 밖의 달로 넘어가면 그 달만 추가로 불러옴
  Future<void> ensureMonth(DateTime month) async {
    if (!usingServer || _from == null || _to == null) return;
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);
    if (!first.isBefore(_from!) && !last.isAfter(_to!)) return;
    try {
      final list = await _fetch(first, last);
      for (final s in list) {
        if (!_items.any((x) => x.id == s.id)) _items.add(s);
      }
      if (first.isBefore(_from!)) _from = first;
      if (last.isAfter(_to!)) _to = last;
      notifyListeners();
    } catch (e) {
      debugPrint('🧪 일정 추가 불러오기 실패: $e');
    }
  }

  Future<List<Schedule>> _fetch(DateTime from, DateTime to) async {
    final data = await _request(
      'GET',
      '/calendar/events',
      query: {'from': _ymd(from), 'to': _ymd(to)},
    );
    final list = (data is Map ? data['events'] : null) as List? ?? [];
    return [
      for (final j in list)
        if (j is Map) Schedule.fromJson(Map<String, dynamic>.from(j)),
    ];
  }

  /// 그 날짜에 걸쳐 있는 일정
  List<Schedule> on(DateTime day) {
    final d = dateOnly(day);
    return _items
        .where(
          (s) => !d.isBefore(dateOnly(s.start)) && !d.isAfter(dateOnly(s.end)),
        )
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
  }

  /// 가장 가까운 일정 (오늘 이후에 끝나는 것 중 가장 먼저 시작) - HOME-06
  Schedule? get next {
    final today = dateOnly(DateTime.now());
    final list = _items.where((s) => !dateOnly(s.end).isBefore(today)).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    return list.isEmpty ? null : list.first;
  }

  bool hasProgram(String programId) =>
      _items.any((s) => s.programId == programId);

  /// 일정 추가: 화면에 먼저 반영 → 서버 저장 실패하면 되돌림
  Future<bool> add(Schedule s) async {
    _items.add(s);
    error = null;
    notifyListeners();
    if (!usingServer) return true;

    try {
      final data = await _request(
        'POST',
        '/calendar/events',
        body: s.toServerJson(),
      );
      final saved = data is Map ? data['event'] : null;
      final i = _items.indexOf(s);
      if (saved is Map && i >= 0) _items[i] = s.withId('${saved['id']}');
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('🧪 일정 저장 실패: $e');
      _items.remove(s);
      error = e is ScheduleApiException ? e.message : '일정을 저장하지 못했어요.';
      notifyListeners();
      return false;
    }
  }

  /// 일정 삭제: 화면에서 먼저 빼고 → 서버 삭제 실패하면 되돌림
  Future<bool> remove(Schedule s) async {
    final i = _items.indexWhere((x) => x.id == s.id);
    if (i < 0) return true;
    final removed = _items.removeAt(i);
    notifyListeners();
    // 임시 일정이거나, 아직 서버 id를 못 받은 일정이면 앱에서만 삭제
    if (!usingServer || !s.id.contains('-')) return true;

    try {
      await _request('DELETE', '/calendar/events/${s.id}');
      return true;
    } catch (e) {
      debugPrint('🧪 일정 삭제 실패: $e');
      _items.insert(i.clamp(0, _items.length), removed);
      notifyListeners();
      return false;
    }
  }

  /// 공모전에서 추가한 일정 빼기 ("캘린더에 추가" 해제)
  Future<bool> removeProgram(String programId) async {
    final targets = _items.where((s) => s.programId == programId).toList();
    var ok = true;
    for (final s in targets) {
      if (!await remove(s)) ok = false;
    }
    return ok;
  }

  /// 로그아웃할 때 비우기 (선택)
  void clear() {
    _items.clear();
    _loadedFor = null;
    _from = null;
    _to = null;
    error = null;
    notifyListeners();
  }

  static List<Schedule> _mock() {
    final t = dateOnly(DateTime.now());
    DateTime at(int offset, int h, int m) =>
        DateTime(t.year, t.month, t.day + offset, h, m);
    return [
      Schedule(
        id: 'm1',
        title: '2027 AI 해커톤 접수',
        start: at(0, 23, 59),
        end: at(0, 23, 59),
        note: '23:59 마감',
      ),
      Schedule(
        id: 'm2',
        title: '웹 개발 아이디어 공모전',
        start: at(0, 9, 0),
        end: at(0, 9, 0),
        note: '접수 시작',
      ),
      Schedule(
        id: 'm3',
        title: '제8회 한국코드페어 해커톤',
        programId: 'p2',
        category: '해커톤',
        start: at(5, 10, 0),
        end: at(5, 18, 0),
      ),
      Schedule(
        id: 'm4',
        title: '고등학생 AI·SW 개발 공모전 마감',
        programId: 'p3',
        category: '공모전',
        start: at(9, 23, 59),
        end: at(9, 23, 59),
        note: '23:59 마감',
      ),
      Schedule(
        id: 'm5',
        title: '정보처리기능사 실기',
        start: at(-6, 9, 0),
        end: at(-6, 12, 0),
      ),
    ];
  }
}

final scheduleStore = ScheduleStore();
