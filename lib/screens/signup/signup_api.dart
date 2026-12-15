import 'dart:async';

import 'package:flutter/foundation.dart';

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
  const OnboardingOption(this.id, this.name);

  factory OnboardingOption.fromJson(Map<String, dynamic> j) =>
      OnboardingOption((j['id'] as num).toInt(), j['name'] as String? ?? '');
}

/// 서버 /onboarding/options를 못 받을 때 쓰는 기본값 (서버 값과 동일)
const _fallbackJobs = [
  OnboardingOption(1, '프론트엔드'),
  OnboardingOption(2, '백엔드'),
  OnboardingOption(3, '모바일 앱'),
  OnboardingOption(4, 'AI & 데이터'),
  OnboardingOption(5, '게임 클라이언트'),
  OnboardingOption(6, '게임 서버'),
  OnboardingOption(7, '시스템 & 임베디드'),
  OnboardingOption(8, '풀스택'),
  OnboardingOption(9, '개발'),
];

const _fallbackTypes = [
  OnboardingOption(1, '해커톤'),
  OnboardingOption(2, '교내 공모전'),
  OnboardingOption(3, '교외 공모전'),
  OnboardingOption(4, '대외활동 및 프로젝트'),
  OnboardingOption(5, '자격증'),
  OnboardingOption(6, '기타'),
];

/// 띄어쓰기 무시하고 비교 ("게임서버" == "게임 서버")
String _norm(String s) => s.replaceAll(' ', '').toLowerCase();

int? _representativeJobId(
  Iterable<String> interests,
  List<OnboardingOption> jobs,
) {
  final idsByName = {for (final job in jobs) _norm(job.name): job.id};
  int? generalDevelopmentId;
  for (final interest in interests) {
    final name = _norm(interest);
    final id = idsByName[name];
    if (name == '개발') {
      generalDevelopmentId = id;
    } else if (id != null) {
      return id;
    }
  }
  return generalDevelopmentId;
}

class SignupApi {
  /// 학교 검색 (2글자 이상, 로그인 불필요)
  static Future<List<SchoolResult>> searchSchools(String keyword) async {
    final data = await api.get('/schools', query: {'keyword': keyword});
    final list = (data is Map ? data['schools'] : null) as List? ?? [];
    return [
      for (final s in list) SchoolResult.fromJson(Map<String, dynamic>.from(s)),
    ];
  }

  /// 선택지 조회. 실패하면 기본값 사용
  static Future<(List<OnboardingOption>, List<OnboardingOption>)>
  _loadOptions() async {
    try {
      final options = await api
          .get('/onboarding/options')
          .timeout(const Duration(seconds: 15));
      final jobs = [
        for (final j in options['jobs'] as List? ?? [])
          OnboardingOption.fromJson(Map<String, dynamic>.from(j)),
      ];
      final types = [
        for (final t in options['challenge_activity_types'] as List? ?? [])
          OnboardingOption.fromJson(Map<String, dynamic>.from(t)),
      ];
      if (jobs.isEmpty || types.isEmpty) throw Exception('빈 선택지');
      return (jobs, types);
    } catch (e) {
      debugPrint('🧪 선택지 조회 실패 → 기본값 사용: $e');
      return (_fallbackJobs, _fallbackTypes);
    }
  }

  /// 프로필 저장 (로그인 필요)
  static Future<void> saveProfile(SignupData d) async {
    final (jobs, types) = await _loadOptions();

    final jobId = _representativeJobId(d.interests, jobs);
    if (jobId == null) {
      throw ApiException(503, '직무 선택지를 확인하지 못했어요. 잠시 후 다시 시도해 주세요.');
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
