import 'package:flutter/foundation.dart';

import 'api_client.dart';

/// 서버 프로필 (GET /profiles/me)
class UserProfile {
  const UserProfile({
    required this.name,
    this.schoolName,
    this.schoolCode,
    this.educationOfficeCode,
    this.grade,
    this.classNumber,
    this.studentNumber,
    this.jobId,
    this.experienceLevel,
  });

  final String name;
  final String? schoolName;
  final String? schoolCode;
  final String? educationOfficeCode;
  final int? grade;
  final int? classNumber;
  final int? studentNumber;
  final int? jobId;
  final String? experienceLevel; // 입문 / 초급 / 중급 / 상급

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
    name: (j['name'] as String?)?.trim() ?? '',
    schoolName: j['school_name'] as String?,
    schoolCode: j['school_code'] as String?,
    educationOfficeCode: j['education_office_code'] as String?,
    grade: (j['grade'] as num?)?.toInt(),
    classNumber: (j['class_number'] as num?)?.toInt(),
    studentNumber: (j['student_number'] as num?)?.toInt(),
    jobId: (j['job_id'] as num?)?.toInt(),
    experienceLevel: j['experience_level'] as String?,
  );

  UserProfile copyWith({int? jobId}) => UserProfile(
    name: name,
    schoolName: schoolName,
    schoolCode: schoolCode,
    educationOfficeCode: educationOfficeCode,
    grade: grade,
    classNumber: classNumber,
    studentNumber: studentNumber,
    jobId: jobId ?? this.jobId,
    experienceLevel: experienceLevel,
  );
}

/// 희망 직무 선택지 (/onboarding/options의 jobs)
class JobOption {
  const JobOption(this.id, this.name);
  final int id;
  final String name;
}

class ProfileStore extends ChangeNotifier {
  UserProfile? profile;
  String? jobName; // 희망 직무 이름 (예: 프론트엔드)
  List<int> activityTypeIds = [];
  List<JobOption> jobs = []; // 서버 직무 목록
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
      activityTypeIds = ids is List
          ? ids.whereType<num>().map((e) => e.toInt()).toList()
          : [];
      debugPrint('🧪 프로필 불러오기 성공: ${profile?.name}');
      await _loadJobName();
    } catch (e) {
      error = e is ApiException ? e.message : '프로필을 불러오지 못했어요.';
      debugPrint('🧪 프로필 불러오기 실패: $e');
    }

    loading = false;
    notifyListeners();
  }

  /// 서버 직무 목록 불러오기 (PROFILE-04 화면에서 사용)
  Future<List<JobOption>> loadJobs() async {
    final data = await api.get('/onboarding/options');
    final list = data is Map ? data['jobs'] as List? : null;
    jobs = [
      for (final j in list ?? const [])
        if (j is Map && j['id'] is num)
          JobOption((j['id'] as num).toInt(), '${j['name'] ?? ''}'),
    ];
    return jobs;
  }

  /// job_id → 직무 이름
  Future<void> _loadJobName() async {
    final id = profile?.jobId;
    if (id == null) {
      jobName = null;
      return;
    }
    try {
      final list = jobs.isEmpty ? await loadJobs() : jobs;
      final match = list.where((j) => j.id == id);
      jobName = match.isEmpty ? null : match.first.name;
    } catch (e) {
      debugPrint('🧪 직무 이름 불러오기 실패: $e');
    }
  }

  /// 희망 직무 변경 (PROFILE-04)
  /// PUT /profiles/me는 전체 저장이라 기존 프로필 값을 모두 같이 보냄
  Future<void> updateJob(JobOption job) async {
    final p = profile;
    if (p == null || p.name.isEmpty) {
      throw ApiException(400, '프로필 정보가 없어요. 회원가입을 먼저 완료해 주세요.');
    }

    await api.put(
      '/profiles/me',
      body: {
        'name': p.name,
        'school_name': p.schoolName,
        'school_code': p.schoolCode,
        'education_office_code': p.educationOfficeCode,
        'grade': p.grade,
        'class_number': p.classNumber,
        'student_number': p.studentNumber,
        'job_id': job.id,
        'experience_level': p.experienceLevel,
        'challenge_activity_type_ids': activityTypeIds,
      },
    );

    profile = p.copyWith(jobId: job.id);
    jobName = job.name;
    debugPrint('🧪 희망 직무 저장 성공: ${job.name}');
    notifyListeners();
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
