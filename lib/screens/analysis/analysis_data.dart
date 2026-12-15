import 'package:flutter/material.dart';

import '../../core/activity_store.dart';

/// 그래프·목록에 쓰는 카테고리 순서
const categoryOrder = [
  ActivityCategory.project,
  ActivityCategory.award,
  ActivityCategory.certificate,
  ActivityCategory.activity,
];

/// 카테고리별 그래프 색
Color categoryColor(ActivityCategory c) => switch (c) {
  ActivityCategory.project => const Color(0xFF0A7AFF),
  ActivityCategory.award => const Color(0xFF14C2FF),
  ActivityCategory.certificate => const Color(0xFF8B6CF6),
  ActivityCategory.activity => const Color(0xFFFF6B2C),
};

/// 활동이 속하는 달: 완료 = 종료일, 진행 중 = 이번 달
DateTime activityMonth(Activity a) {
  final d = a.inProgress ? DateTime.now() : a.end;
  return DateTime(d.year, d.month);
}

/// 목록에 표시할 날짜: 완료 = 종료일, 진행 중 = 시작일
DateTime activityDate(Activity a) => a.inProgress ? a.start : a.end;

bool sameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

List<Activity> allActivities() =>
    activityStore.sorted(newestFirst: true, category: null);

List<Activity> activitiesIn(DateTime month) =>
    allActivities().where((a) => sameMonth(activityMonth(a), month)).toList();

Map<ActivityCategory, int> countByCategory(List<Activity> list) {
  final m = {for (final c in categoryOrder) c: 0};
  for (final a in list) {
    m[a.category] = (m[a.category] ?? 0) + 1;
  }
  return m;
}

/// 선택한 달을 마지막으로 하는 6개월
List<DateTime> lastSixMonths(DateTime end) => [
  for (var i = 5; i >= 0; i--) DateTime(end.year, end.month - i),
];

String monthTitle(DateTime m) => '${m.year}년 ${m.month}월';

String twoDigits(int n) => n.toString().padLeft(2, '0');

/// 받침 있으면 a, 없으면 b (예: 이/가, 은/는)
String josa(String word, String a, String b) {
  if (word.isEmpty) return b;
  final code = word.codeUnitAt(word.length - 1) - 0xAC00;
  if (code < 0 || code > 11171) return b;
  return code % 28 != 0 ? a : b;
}

// ───────── AI 진단 (임시: 개수로 계산) ─────────
class Diagnosis {
  const Diagnosis(this.title, this.points);
  final String title;
  final List<String> points;
}

/// TODO(백엔드): Gemini API 결과로 교체 (ANALYSIS-02)
Diagnosis? buildDiagnosis(List<Activity> all) {
  if (all.length < 3) return null;
  final counts = countByCategory(all);
  final sorted = [...categoryOrder]
    ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  final most = sorted.first;
  final least = sorted.last;
  return Diagnosis('${least.label} 경험을 더 쌓아보세요', [
    '${most.label}${josa(most.label, '이', '가')} ${counts[most]}개로 가장 많은 비중을 차지해요.',
    '${least.label}${josa(least.label, '은', '는')} ${counts[least]}개로 다른 활동에 비해 적어요.',
    '다양한 경험을 쌓기 위해\nIT·개발 ${least.label}에 도전해보세요.',
  ]);
}

// ───────── AI 추천 활동 (임시 데이터) ─────────
class RecItem {
  const RecItem({
    required this.title,
    required this.host,
    required this.poster,
    required this.tags,
    required this.views,
  });
  final String title;
  final String host;
  final String poster;
  final List<String> tags;
  final int views;
}

/// TODO(백엔드): RECOMMEND 결과로 교체
const mockAnalysisRecommend = [
  RecItem(
    title: '제4회 스마트축산 AI 경진대회',
    host: '농림축산식품부',
    poster: 'assets/images/home/poster_1.png',
    tags: ['인기', '대회'],
    views: 378,
  ),
  RecItem(
    title: '제 1회 일상뒤집기 AI 어플 아이디어 공모전',
    host: '나무서원',
    poster: 'assets/images/home/poster_2.png',
    tags: ['인기', '공모전'],
    views: 501,
  ),
  RecItem(
    title: '2026 청소년 해커톤',
    host: '과학기술정보통신부',
    poster: 'assets/images/home/poster_3.png',
    tags: ['신규', '해커톤'],
    views: 214,
  ),
];

/// 태그 색 (배경, 글씨)
(Color, Color) tagColors(String tag) => switch (tag) {
  '인기' => (const Color(0xFFFFE8EC), const Color(0xFFFF4D6A)),
  '신규' => (const Color(0xFFE8F3FF), const Color(0xFF038AFE)),
  '대회' => (const Color(0xFFF0EAFF), const Color(0xFF8B6CF6)),
  '공모전' => (const Color(0xFFE6F8EC), const Color(0xFF22B45A)),
  '해커톤' => (const Color(0xFFFFF1E6), const Color(0xFFFF7A1A)),
  _ => (const Color(0xFFF2F4F7), const Color(0xFF8F8F9B)),
};
