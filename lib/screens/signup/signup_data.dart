// 회원가입 단계별 입력값 모음
class SignupData {
  String email = '';
  String password = '';
  String name = '';
  String school = '';
  String grade = '';
  String classNum = '';
  String number = '';
  final Set<String> interests = {};
  String? experience;
  final Set<String> activities = {};

  // 백엔드 profiles 테이블 컬럼명은 백엔드 담당이랑 맞추기
  Map<String, dynamic> toProfileJson() => {
    'name': name,
    'school': school,
    'grade': int.tryParse(grade),
    'class_num': int.tryParse(classNum),
    'student_num': int.tryParse(number),
    'interests': interests.toList(),
    'experience': experience,
    'activities': activities.toList(),
  };
}
