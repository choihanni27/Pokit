import '../../core/api_client.dart';
import 'signup_data.dart';

class SchoolResult {
  final String name;
  final String? code;
  final String? officeCode;
  final String? officeName;
  final String? address;

  SchoolResult({
    required this.name,
    this.code,
    this.officeCode,
    this.officeName,
    this.address,
  });

  factory SchoolResult.fromJson(Map<String, dynamic> j) => SchoolResult(
    name: j['school_name'] as String? ?? '',
    code: j['school_code'] as String?,
    officeCode: j['education_office_code'] as String?,
    officeName: j['education_office_name'] as String?,
    address: j['address'] as String?,
  );
}

class OnboardingOption {
  final int id;
  final String name;
  OnboardingOption(this.id, this.name);

  factory OnboardingOption.fromJson(Map<String, dynamic> j) =>
      OnboardingOption((j['id'] as num).toInt(), j['name'] as String? ?? '');
}

/// 띄어쓰기 무시하고 비교 ("게임서버" == "게임 서버")
String _norm(String s) => s.replaceAll(' ', '').toLowerCase();

class SignupApi {
  /// 학교 검색 (2글자 이상, 로그인 불필요)
  static Future<List<SchoolResult>> searchSchools(String keyword) async {
    final data = await api.get('/schools', query: {'keyword': keyword});
    final list = (data is Map ? data['schools'] : null) as List? ?? [];
    return [
      for (final s in list) SchoolResult.fromJson(Map<String, dynamic>.from(s)),
    ];
  }

  /// 프로필 저장 (로그인 필요)
  static Future<void> saveProfile(SignupData d) async {
    final options = await api.get('/onboarding/options');
    final jobs = [
      for (final j in options['jobs'] as List? ?? [])
        OnboardingOption.fromJson(Map<String, dynamic>.from(j)),
    ];
    final types = [
      for (final t in options['challenge_activity_types'] as List? ?? [])
        OnboardingOption.fromJson(Map<String, dynamic>.from(t)),
    ];

    // 관심 분야 중 서버 직무와 이름이 같은 첫 번째 것
    int? jobId;
    for (final interest in d.interests) {
      final match = jobs.where((j) => _norm(j.name) == _norm(interest));
      if (match.isNotEmpty) {
        jobId = match.first.id;
        break;
      }
    }

    // 도전 활동 key → 서버 ID
    final typeIds = <int>[];
    for (final key in d.activities) {
      final name = activityTypeNames[key];
      if (name == null) continue;
      final match = types.where((t) => _norm(t.name) == _norm(name));
      if (match.isNotEmpty) typeIds.add(match.first.id);
    }

    await api.put(
      '/profiles/me',
      body: {
        'name': d.name,
        'school_name': d.school.isEmpty ? null : d.school,
        'school_code': d.schoolCode,
        'education_office_code': d.educationOfficeCode,
        'grade': int.tryParse(d.grade),
        'class_number': int.tryParse(d.classNum),
        'student_number': int.tryParse(d.number),
        'job_id': jobId,
        'experience_level': experienceLevelNames[d.experience],
        'challenge_activity_type_ids': typeIds,
      },
    );
  }
}
