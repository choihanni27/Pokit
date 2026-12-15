import 'package:flutter/foundation.dart';

/// 알림 종류 (종류에 따라 아이콘이 달라짐)
enum NoticeType {
  notice, // 📢 이벤트, 점검, 신규 기능
  schedule, // 📅 마감 임박, 접수 시작
  newProgram, // 🏆 새 공모전, 해커톤
  analysis, // 📊 분석 완료, AI 리포트
  badge, // 🏅 배지 획득
}

class AppNotification {
  final String id;
  final NoticeType type;
  final String title;
  final String body;
  final DateTime date;
  final bool pinned;
  bool read;

  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.date,
    this.pinned = false,
    this.read = false,
  });
}

/// false로 바꾸면 "알림 없음" 화면 미리보기
const bool useMockNotifications = true;

class NotificationStore extends ChangeNotifier {
  NotificationStore() {
    if (useMockNotifications) _items.addAll(_mockNotifications());
  }

  final List<AppNotification> _items = [];

  /// 고정 알림이 맨 위, 나머지는 최신순
  List<AppNotification> get items {
    final list = [..._items];
    list.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.date.compareTo(a.date);
    });
    return list;
  }

  /// 홈 화면 종 아이콘(on/off)에 사용
  bool get hasUnread => _items.any((n) => !n.read);

  void markRead(String id) {
    final i = _items.indexWhere((n) => n.id == id);
    if (i == -1 || _items[i].read) return;
    _items[i].read = true;
    notifyListeners();
  }

  void markAllRead() {
    for (final n in _items) {
      n.read = true;
    }
    notifyListeners();
  }

  void remove(String id) {
    _items.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  // TODO(백엔드): Supabase에서 알림 불러오기 (HOME-01: D-3, D-1, 시작일, 새 추천)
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
