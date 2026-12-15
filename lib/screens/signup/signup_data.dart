/// 회원가입 단계에서 입력받는 값
class SignupData {
  String email = '';
  String password = '';
  String otp = ''; // 이메일 인증번호

  String name = '';

  String school = '';
  String? schoolCode;
  String? educationOfficeCode;
  String grade = '';
  String classNum = '';
  String number = '';

  /// 선택한 순서대로 저장 (첫 번째로 서버 직무와 맞는 것이 희망 직무)
  final List<String> interests = [];

  /// entry / beginner / intermediate / expert
  String? experience;

  /// hackathon / school_contest / external_contest / activity_project / certificate
  final List<String> activities = [];
}

/// 개발 경험 key → 서버 값
const experienceLevelNames = {
  'entry': '입문',
  'beginner': '초급',
  'intermediate': '중급',
  'expert': '상급',
};

/// 도전 활동 key → 서버 선택지 이름
const activityTypeNames = {
  'hackathon': '해커톤',
  'school_contest': '교내 공모전',
  'external_contest': '교외 공모전',
  'activity_project': '대외활동 및 프로젝트',
  'certificate': '자격증',
};
