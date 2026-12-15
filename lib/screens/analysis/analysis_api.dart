import '../../core/api_client.dart';

class AnalysisResult {
  final String id;
  final int activityCount;
  final DateTime? analyzedAt;
  final List<String> strengths;
  final List<String> weaknesses;
  final String feedback;
  final bool isStale; // 분석 후 활동·프로필이 바뀌었으면 true

  AnalysisResult({
    required this.id,
    required this.activityCount,
    required this.analyzedAt,
    required this.strengths,
    required this.weaknesses,
    required this.feedback,
    required this.isStale,
  });

  factory AnalysisResult.fromJson(Map<String, dynamic> j) => AnalysisResult(
    id: '${j['id']}',
    activityCount: (j['activity_count'] as num?)?.toInt() ?? 0,
    analyzedAt: DateTime.tryParse('${j['analyzed_at']}')?.toLocal(),
    strengths: List<String>.from(j['strengths'] ?? const []),
    weaknesses: List<String>.from(j['weaknesses'] ?? const []),
    feedback: j['feedback'] as String? ?? '',
    isStale: j['is_stale'] == true,
  );
}

class AnalysisApi {
  /// 최근 분석 결과 (없으면 null)
  static Future<AnalysisResult?> fetchLatest() async {
    final data = await api.get('/analysis/me');
    final a = data is Map ? data['analysis'] : null;
    if (a == null) return null;
    return AnalysisResult.fromJson(Map<String, dynamic>.from(a));
  }

  /// 새 분석 생성 (본문 없이 호출)
  static Future<AnalysisResult> create() async {
    final data = await api.post('/analysis');
    return AnalysisResult.fromJson(Map<String, dynamic>.from(data['analysis']));
  }
}
