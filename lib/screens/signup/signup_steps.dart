import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../theme/app_colors.dart';
import '../../widgets/pokit_widgets.dart';
import 'signup_api.dart';
import 'signup_data.dart';

// ─────────────── 1. 이메일 ───────────────
class EmailStep extends StatefulWidget {
  const EmailStep({super.key, required this.data, required this.onNext});
  final SignupData data;
  final VoidCallback onNext;

  @override
  State<EmailStep> createState() => _EmailStepState();
}

class _EmailStepState extends State<EmailStep> {
  late final _c = TextEditingController(text: widget.data.email);
  static final _emailReg = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  bool get _valid => _emailReg.hasMatch(_c.text.trim());

  void _submit() {
    widget.data.email = _c.text.trim();
    // 중복 확인은 비밀번호 단계 후 가입할 때 처리
    widget.onNext();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StepLayout(
      title: '이메일을\n입력해주세요',
      buttonText: '다음',
      onNext: _valid ? _submit : null,
      child: Padding(
        padding: const EdgeInsets.only(top: 24),
        child: UnderlineField(
          controller: _c,
          hint: '이메일을 입력해주세요',
          keyboardType: TextInputType.emailAddress,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) {
            if (_valid) _submit();
          },
        ),
      ),
    );
  }
}

// ─────────────── 2. 비밀번호 ───────────────
class PasswordStep extends StatefulWidget {
  const PasswordStep({super.key, required this.data, required this.onNext});
  final SignupData data;
  final VoidCallback onNext;

  @override
  State<PasswordStep> createState() => _PasswordStepState();
}

class _PasswordStepState extends State<PasswordStep> {
  late final _pw = TextEditingController(text: widget.data.password);
  late final _pw2 = TextEditingController(text: widget.data.password);

  bool get _pwValid =>
      _pw.text.length >= 8 &&
      RegExp(r'[A-Za-z]').hasMatch(_pw.text) &&
      RegExp(r'\d').hasMatch(_pw.text);

  bool get _match => _pw2.text.isNotEmpty && _pw.text == _pw2.text;

  String? get _pwMsg {
    if (_pw.text.isEmpty) return null;
    if (_pw.text.length < 8) return '8자리가 아니에요.';
    if (!_pwValid) return '영문과 숫자를 함께 사용해주세요.';
    return '사용 가능한 비밀번호입니다.';
  }

  String? get _pw2Msg {
    if (_pw2.text.isEmpty) return null;
    return _match ? '비밀번호가 일치합니다.' : '비밀번호가 일치하지 않습니다.';
  }

  @override
  void dispose() {
    _pw.dispose();
    _pw2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StepLayout(
      title: '비밀번호 입력',
      titleGap: 12,
      buttonText: '다음',
      onNext: _pwValid && _match
          ? () {
              widget.data.password = _pw.text;
              widget.onNext();
            }
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UnderlineField(
            controller: _pw,
            hint: '8자리 이상 입력해주세요',
            obscure: true,
            autofocus: true,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
          ),
          FieldMessage(_pwMsg, success: _pwValid),
          const SizedBox(height: 8),
          const Text('비밀번호 확인', style: kStepTitleStyle),
          const SizedBox(height: 12),
          UnderlineField(
            controller: _pw2,
            hint: '다시 한번 입력해주세요',
            obscure: true,
            onChanged: (_) => setState(() {}),
          ),
          FieldMessage(_pw2Msg, success: _match),
        ],
      ),
    );
  }
}

// ─────────────── 3. 이메일 인증 (신규) ───────────────
class VerifyStep extends StatefulWidget {
  const VerifyStep({
    super.key,
    required this.data,
    required this.onNext,
    required this.onResend,
  });
  final SignupData data;
  final VoidCallback onNext;
  final Future<void> Function() onResend;

  @override
  State<VerifyStep> createState() => _VerifyStepState();
}

class _VerifyStepState extends State<VerifyStep> {
  final _c = TextEditingController();
  bool _resending = false;

  bool get _valid => _c.text.length >= 6;

  void _submit() {
    widget.data.otp = _c.text;
    widget.onNext();
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    await widget.onResend();
    if (mounted) setState(() => _resending = false);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StepLayout(
      title: '이메일로 받은\n인증번호를 입력해주세요',
      subtitle: '${widget.data.email}로 인증번호를 보냈어요',
      buttonText: '인증하기',
      onNext: _valid ? _submit : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UnderlineField(
            controller: _c,
            hint: '인증번호를 입력해주세요',
            keyboardType: TextInputType.number,
            maxLength: 8,
            autofocus: true,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (_valid) _submit();
            },
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _resending ? null : _resend,
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            child: Text(
              _resending ? '보내는 중...' : '인증번호 다시 받기',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────── 4. 이름 ───────────────
class NameStep extends StatefulWidget {
  const NameStep({super.key, required this.data, required this.onNext});
  final SignupData data;
  final VoidCallback onNext;

  @override
  State<NameStep> createState() => _NameStepState();
}

class _NameStepState extends State<NameStep> {
  late final _c = TextEditingController(text: widget.data.name);

  bool get _valid => _c.text.trim().isNotEmpty;

  void _submit() {
    widget.data.name = _c.text.trim();
    widget.onNext();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StepLayout(
      title: '이름을\n작성해주세요',
      subtitle: 'Pokit에서 사용할 이름을 적어주세요',
      buttonText: '다음',
      onNext: _valid ? _submit : null,
      child: UnderlineField(
        controller: _c,
        hint: '이름을 입력해주세요',
        maxLength: 20,
        autofocus: true,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) {
          if (_valid) _submit();
        },
      ),
    );
  }
}

// ─────────────── 5. 학교 / 학년 / 반 / 번호 ───────────────
class SchoolStep extends StatefulWidget {
  const SchoolStep({super.key, required this.data, required this.onNext});
  final SignupData data;
  final VoidCallback onNext;

  @override
  State<SchoolStep> createState() => _SchoolStepState();
}

class _SchoolStepState extends State<SchoolStep> {
  final _search = TextEditingController();
  late final _schoolField = TextEditingController(text: widget.data.school);
  late final _grade = TextEditingController(text: widget.data.grade);
  late final _class = TextEditingController(text: widget.data.classNum);
  late final _number = TextEditingController(text: widget.data.number);
  String? _selected;

  // 검색 상태
  Timer? _debounce;
  int _searchId = 0;
  bool _searching = false;
  String? _searchError;
  List<SchoolResult> _results = [];

  @override
  void initState() {
    super.initState();
    _selected = widget.data.school.isEmpty ? null : widget.data.school;
  }

  /// 입력 멈추고 0.4초 뒤에 검색 (글자마다 서버 호출 방지)
  void _onSearchChanged(String _) {
    _debounce?.cancel();
    final q = _search.text.trim();
    setState(() {
      _searchError = null;
      if (q.length < 2) {
        _results = [];
        _searching = false;
      }
    });
    if (q.length < 2) return;
    _debounce = Timer(const Duration(milliseconds: 400), () => _runSearch(q));
  }

  Future<void> _runSearch(String q) async {
    final id = ++_searchId;
    setState(() => _searching = true);
    try {
      final r = await SignupApi.searchSchools(q);
      if (!mounted || id != _searchId) return; // 예전 검색 결과는 무시
      setState(() => _results = r);
    } on ApiException catch (e) {
      if (!mounted || id != _searchId) return;
      setState(() {
        _results = [];
        _searchError = e.message;
      });
    } finally {
      if (mounted && id == _searchId) setState(() => _searching = false);
    }
  }

  bool get _gradeError {
    if (_grade.text.isEmpty) return false;
    final g = int.tryParse(_grade.text);
    return g == null || g < 1 || g > 3;
  }

  bool get _valid =>
      _selected != null &&
      _grade.text.isNotEmpty &&
      !_gradeError &&
      _class.text.isNotEmpty &&
      _number.text.isNotEmpty;

  void _select(SchoolResult s) {
    FocusScope.of(context).unfocus();
    widget.data
      ..schoolCode = s.code
      ..educationOfficeCode = s.officeCode;
    setState(() {
      _selected = s.name;
      _schoolField.text = s.name;
    });
  }

  void _reset() {
    widget.data
      ..schoolCode = null
      ..educationOfficeCode = null;
    setState(() {
      _selected = null;
      _search.clear();
      _results = [];
      _searchError = null;
    });
  }

  void _submit() {
    widget.data
      ..school = _selected!
      ..grade = _grade.text
      ..classNum = _class.text
      ..number = _number.text;
    widget.onNext();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _schoolField.dispose();
    _grade.dispose();
    _class.dispose();
    _number.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StepLayout(
      title: '현재 어느학교에\n다니고 있나요?',
      subtitle: '학교를 선택하면 관련 활동을 추천해드려요',
      titleGap: 16,
      buttonText: '다음',
      onNext: _valid ? _submit : null,
      child: _selected == null ? _buildSearch() : _buildInfo(),
    );
  }

  Widget _buildSearch() {
    final q = _search.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        UnderlineField(
          controller: _search,
          hint: '학교명을 검색해주세요',
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 8, right: 6),
            child: Icon(Icons.search, color: AppColors.placeholder, size: 24),
          ),
          onChanged: _onSearchChanged,
        ),
        if (q.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: _resultBody(q),
          ),
        ],
      ],
    );
  }

  Widget _resultBody(String q) {
    if (q.length < 2) return _info('2글자 이상 입력해주세요');
    if (_searching) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }
    if (_searchError != null) return _info(_searchError!);
    if (_results.isEmpty) return _info('검색 결과가 없어요');

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 320),
      child: ListView(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        children: [
          for (final s in _results)
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                highlightColor: AppColors.fieldBg,
                splashColor: Colors.transparent,
                onTap: () => _select(s),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.name,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.textDark,
                        ),
                      ),
                      if ((s.address ?? '').isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          s.address!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _info(String text) => Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          text,
          style: const TextStyle(fontSize: 15, color: AppColors.textSecondary),
        ),
      );

  Widget _buildInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UnderlineField(
          controller: _schoolField,
          label: '학교',
          alwaysShowLabel: true,
          readOnly: true,
          onTap: _reset, // 탭하면 다시 검색
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: _numField(_grade, '학년', 1)),
            const SizedBox(width: 32),
            Expanded(child: _numField(_class, '반', 2)),
            const SizedBox(width: 32),
            Expanded(child: _numField(_number, '번호', 2)),
          ],
        ),
        FieldMessage(_gradeError ? '학년은 1~3 사이로 입력해주세요.' : null),
      ],
    );
  }

  Widget _numField(TextEditingController c, String label, int maxLen) {
    return UnderlineField(
      controller: c,
      label: label,
      keyboardType: TextInputType.number,
      maxLength: maxLen,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (_) => setState(() {}),
    );
  }
}

// ─────────────── 6. 관심 분야 (복수 선택) ───────────────
const _interestOptions = [
  '백엔드',
  '프론트엔드',
  '개발',
  '모바일 앱',
  '게임 클라이언트',
  'AI & 데이터',
  '풀스택',
  '시스템 & 임베디드',
  '게임서버',
];

class InterestStep extends StatefulWidget {
  const InterestStep({super.key, required this.data, required this.onNext});
  final SignupData data;
  final VoidCallback onNext;

  @override
  State<InterestStep> createState() => _InterestStepState();
}

class _InterestStepState extends State<InterestStep> {
  @override
  Widget build(BuildContext context) {
    final selected = widget.data.interests;
    return StepLayout(
      title: '어떤 분야에\n관심이 있나요?',
      subtitle: '관심있는 분야를 모두 선택해주세요',
      titleGap: 16,
      buttonText: '다음(1/3)',
      onNext: selected.isNotEmpty ? widget.onNext : null,
      child: Wrap(
        spacing: 8,
        runSpacing: 10,
        children: [
          for (final item in _interestOptions)
            PokitChip(
              label: item,
              selected: selected.contains(item),
              onTap: () => setState(() {
                selected.contains(item)
                    ? selected.remove(item)
                    : selected.add(item);
              }),
            ),
        ],
      ),
    );
  }
}

// ─────────────── 카드 옵션 공통 ───────────────
class _CardOption {
  const _CardOption(this.key, this.title, this.subtitle, this.asset, this.icon);
  final String key;
  final String title;
  final String subtitle;
  final String asset;
  final IconData icon;
}

// ─────────────── 7. 개발 경험 (단일 선택) ───────────────
const _iconDir = 'assets/images/onboarding_icons';

const _experienceOptions = [
  _CardOption(
    'entry',
    '입문',
    '이제 개발을 배우기 시작했어요',
    '$_iconDir/level_1_icon.png',
    Icons.menu_book_rounded,
  ),
  _CardOption(
    'beginner',
    '초급',
    '간단한 프로젝트를 만들어봤어요',
    '$_iconDir/level_2_icon.png',
    Icons.flag_rounded,
  ),
  _CardOption(
    'intermediate',
    '중급',
    '여러 프로젝트를 진행해봤어요',
    '$_iconDir/level_3_icon.png',
    Icons.laptop_mac_rounded,
  ),
  _CardOption(
    'expert',
    '경험이 많아요',
    '협업이나 심화 프로젝트 경험이 있어요',
    '$_iconDir/level_4_icon.png',
    Icons.workspace_premium_rounded,
  ),
];

class ExperienceStep extends StatefulWidget {
  const ExperienceStep({super.key, required this.data, required this.onNext});
  final SignupData data;
  final VoidCallback onNext;

  @override
  State<ExperienceStep> createState() => _ExperienceStepState();
}

class _ExperienceStepState extends State<ExperienceStep> {
  @override
  Widget build(BuildContext context) {
    return StepLayout(
      title: '지금까지 개발 경험은\n어느 정도인가요?',
      subtitle: '현재 나에게 가장 가까운 항목을 선택해주세요',
      titleGap: 20,
      buttonText: '다음(2/3)',
      onNext: widget.data.experience != null ? widget.onNext : null,
      child: Column(
        children: [
          for (final o in _experienceOptions)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SelectCard(
                title: o.title,
                subtitle: o.subtitle,
                iconAsset: o.asset,
                fallbackIcon: o.icon,
                selected: widget.data.experience == o.key,
                onTap: () => setState(() => widget.data.experience = o.key),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────── 8. 도전하고 싶은 활동 (복수 선택) ───────────────
const _activityOptions = [
  _CardOption(
    'hackathon',
    '해커톤',
    '제한된 시간 동안 개발하기',
    '$_iconDir/Hackathon_icon.png',
    Icons.code_rounded,
  ),
  _CardOption(
    'school_contest',
    '교내 공모전',
    '학교 내에서 진행되는 공모전',
    '$_iconDir/In-School-Competitions_icon.png',
    Icons.description_rounded,
  ),
  _CardOption(
    'external_contest',
    '교외 공모전',
    '학교 밖에서 진행되는 공모전',
    '$_iconDir/External-Competitions_icon.png',
    Icons.emoji_events_rounded,
  ),
  _CardOption(
    'activity_project',
    '대외활동 및 프로젝트',
    '다양한 사람들과 함께하는 활동',
    '$_iconDir/Extracurricular-Activities_icon.png',
    Icons.groups_rounded,
  ),
  _CardOption(
    'certificate',
    '자격증',
    '실력을 증명할 수 있는 자격증 취득',
    '$_iconDir/Certification_icon.png',
    Icons.verified_rounded,
  ),
];

class ActivityStep extends StatefulWidget {
  const ActivityStep({super.key, required this.data, required this.onNext});
  final SignupData data;
  final VoidCallback onNext;

  @override
  State<ActivityStep> createState() => _ActivityStepState();
}

class _ActivityStepState extends State<ActivityStep> {
  @override
  Widget build(BuildContext context) {
    final selected = widget.data.activities;
    return StepLayout(
      title: '어떤 활동에\n도전하고 싶나요?',
      subtitle: '관련 공모전과 대회를 추천해 드릴게요',
      titleGap: 20,
      buttonText: '다음(3/3)',
      onNext: selected.isNotEmpty ? widget.onNext : null,
      child: Column(
        children: [
          for (final o in _activityOptions)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SelectCard(
                title: o.title,
                subtitle: o.subtitle,
                iconAsset: o.asset,
                fallbackIcon: o.icon,
                selected: selected.contains(o.key),
                onTap: () => setState(() {
                  selected.contains(o.key)
                      ? selected.remove(o.key)
                      : selected.add(o.key);
                }),
              ),
            ),
        ],
      ),
    );
  }
}
