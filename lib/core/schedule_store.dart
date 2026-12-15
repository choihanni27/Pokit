import 'package:flutter/foundation.dart';

/// 임시 일정 보여줄지 (false면 빈 달력)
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
    if (allDay) return '하루 종일';
    if (dateOnly(start) == dateOnly(end)) return '${hm(start)} ~ ${hm(end)}';
    return '${start.month}.${start.day} ${hm(start)} ~ '
        '${end.month}.${end.day} ${hm(end)}';
  }
}

/// TODO(백엔드): Supabase + 기기 캘린더 연동 (CALENDAR-01)
class ScheduleStore extends ChangeNotifier {
  ScheduleStore() {
    if (useMockSchedules) _items.addAll(_mock());
  }

  final List<Schedule> _items = [];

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

  bool hasProgram(String programId) =>
      _items.any((s) => s.programId == programId);

  void add(Schedule s) {
    _items.add(s);
    notifyListeners();
  }

  void remove(Schedule s) {
    _items.remove(s);
    notifyListeners();
  }

  void removeProgram(String programId) {
    _items.removeWhere((s) => s.programId == programId);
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
