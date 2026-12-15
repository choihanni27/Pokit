import 'package:flutter/material.dart';

const _dir = 'assets/images/onboarding_icons';

/// 활동 카테고리 (순서 = 기록 화면 칩 순서)
enum ActivityCategory {
  project('프로젝트', '$_dir/Hackathon_icon.png', Icons.laptop_mac_rounded),
  award(
    '수상내역',
    '$_dir/External-Competitions_icon.png',
    Icons.emoji_events_rounded,
  ),
  activity(
    '대외활동',
    '$_dir/Extracurricular-Activities_icon.png',
    Icons.groups_rounded,
  ),
  certificate('자격증', '$_dir/Certification_icon.png', Icons.verified_rounded);

  const ActivityCategory(this.label, this.iconAsset, this.fallbackIcon);
  final String label;
  final String iconAsset;
  final IconData fallbackIcon;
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
  final DateTime end;
  final List<String> tags;
  final String description;
  final List<AttachedFile> files;
  final List<String> links;

  /// 정렬 기준 날짜: 진행 중이면 오늘, 완료면 종료일
  DateTime get sortDate => inProgress ? DateTime.now() : end;
}

// ───────── 날짜 표시 ─────────
String _two(int n) => n.toString().padLeft(2, '0');

/// 2026.04.10
String formatDate(DateTime d) => '${d.year}.${_two(d.month)}.${_two(d.day)}';

/// 26.04.10(금)
String formatShortDate(DateTime d) {
  const w = ['월', '화', '수', '목', '금', '토', '일'];
  return '${_two(d.year % 100)}.${_two(d.month)}.${_two(d.day)}(${w[d.weekday - 1]})';
}

/// 활동 목록용: 2026.04.10 ~ 04.12
String periodText(Activity a) {
  final endText = a.start.year == a.end.year
      ? '${_two(a.end.month)}.${_two(a.end.day)}'
      : formatDate(a.end);
  return '${formatDate(a.start)} ~ $endText';
}

/// 홈 최근 활동용: 진행 중 "2026.03.20 ~", 완료 "~ 2026.04.12"
String homePeriodText(Activity a) =>
    a.inProgress ? '${formatDate(a.start)} ~' : '~ ${formatDate(a.end)}';

// ───────── 저장소 ─────────
/// false로 바꾸면 활동이 없는 상태(포트폴리오 비어있음)를 볼 수 있어요
const bool useMockActivities = true;

class ActivityStore extends ChangeNotifier {
  ActivityStore() {
    if (useMockActivities) _items.addAll(_mockActivities());
  }

  final List<Activity> _items = [];

  bool get isEmpty => _items.isEmpty;

  void add(Activity a) {
    _items.add(a);
    notifyListeners();
    // TODO(백엔드): Supabase activities 테이블에 저장
  }

  void remove(String id) {
    _items.removeWhere((a) => a.id == id);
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
