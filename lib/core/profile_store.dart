import 'package:flutter/foundation.dart';

import 'api_client.dart';

/// 서버 프로필 (GET /profiles/me)
class UserProfile {
  const UserProfile({
    required this.name,
    this.schoolName,
    this.grade,
    this.classNumber,
    this.studentNumber,
    this.jobId,
    this.experienceLevel,
  });

  final String name;
  final String? schoolName;
  final int? grade;
  final int? classNumber;
  final int? studentNumber;
  final int? jobId;
  final String? experienceLevel; // 입문 / 초급 / 중급 / 상급

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
    name: (j['name'] as String?)?.trim() ?? '',
    schoolName: j['school_name'] as String?,
    grade: j['grade'] as int?,
    classNumber: j['class_number'] as int?,
    studentNumber: j['student_number'] as int?,
    jobId: j['job_id'] as int?,
    experienceLevel: j['experience_level'] as String?,
  );
}

class ProfileStore extends ChangeNotifier {
  UserProfile? profile;
  String? jobName; // 희망 직무 이름 (예: 프론트엔드)
  List<int> activityTypeIds = [];
  bool loading = false;
  String? error;

  /// 이름 (없으면 빈 문자열)
  String get name => profile?.name ?? '';

  /// "OO님" 에 쓰는 이름 (없으면 '회원')
  String get callName => name.isEmpty ? '회원' : name;

  /// 미림마이스터고등학교 2학년
  String get schoolText {
    final p = profile;
    if (p == null || (p.schoolName ?? '').isEmpty) return '';
    return p.grade == null ? p.schoolName! : '${p.schoolName} ${p.grade}학년';
  }

  /// 내 프로필 불러오기 (로그인 후, 홈 들어올 때)
  Future<void> load() async {
    if (!api.isLoggedIn) {
      clear();
      return;
    }
    if (loading) return;
    loading = true;
    error = null;
    notifyListeners();

    try {
      final data = await api.get('/profiles/me');
      final p = data is Map ? data['profile'] : null;
      profile = p is Map
          ? UserProfile.fromJson(Map<String, dynamic>.from(p))
          : null;
      final ids = data is Map ? data['challenge_activity_type_ids'] : null;
      activityTypeIds = ids is List ? ids.whereType<int>().toList() : [];
      debugPrint('🧪 프로필 불러오기 성공: ${profile?.name}');
      await _loadJobName();
    } catch (e) {
      error = e is ApiException ? e.message : '프로필을 불러오지 못했어요.';
      debugPrint('🧪 프로필 불러오기 실패: $e');
    }

    loading = false;
    notifyListeners();
  }

  /// job_id → 직무 이름 (/onboarding/options)
  Future<void> _loadJobName() async {
    final id = profile?.jobId;
    if (id == null) {
      jobName = null;
      return;
    }
    try {
      final data = await api.get('/onboarding/options');
      final jobs = data is Map ? data['jobs'] as List? : null;
      final job = jobs?.firstWhere(
        (j) => j is Map && j['id'] == id,
        orElse: () => null,
      );
      jobName = job is Map ? job['name'] as String? : null;
    } catch (e) {
      debugPrint('🧪 직무 이름 불러오기 실패: $e');
    }
  }

  /// 로그아웃할 때 비우기
  void clear() {
    profile = null;
    jobName = null;
    activityTypeIds = [];
    error = null;
    loading = false;
    notifyListeners();
  }
}

final profileStore = ProfileStore();
