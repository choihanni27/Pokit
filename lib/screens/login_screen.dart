import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/pokit_widgets.dart';
import 'home_screen.dart';
import 'signup/signup_screen.dart';

const _titleStyle = TextStyle(
  fontSize: 29,
  fontWeight: FontWeight.w700,
  height: 1.2,
  color: AppColors.textPrimary,
);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pw = TextEditingController();
  bool _obscure = true;
  bool _autoLogin = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _pw.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    final email = _email.text.trim();
    final pw = _pw.text;

    if (email.isEmpty || pw.isEmpty) {
      setState(() => _error = '이메일과 비밀번호를 입력해주세요.');
      return;
    }
    if (!supabaseReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('아직 Supabase가 연결되지 않았어요. (UI 테스트 모드)')),
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.auth.signInWithPassword(email: email, password: pw);
      // TODO: _autoLogin == false면 앱 재시작 시 로그아웃 (shared_preferences에 저장)
      // TODO: 온보딩 미완료 계정이면 회원가입 남은 단계로 이동 (AUTH-01)
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
            (route) => false,
      );
    } on AuthException {
      if (mounted) setState(() => _error = '이메일 또는 비밀번호가 올바르지 않습니다.');
    } catch (_) {
      if (mounted) setState(() => _error = '네트워크 오류가 발생했어요. 잠시 후 다시 시도해주세요.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 22),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 28, bottom: 20),
            child: Center(
              // 내용 전체 너비 353 고정
              child: SizedBox(
                width: 353,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 8. 로고 + "에" 바닥선 맞춤
                    Text.rich(
                      TextSpan(
                        style: _titleStyle,
                        children: [
                          WidgetSpan(
                            alignment: PlaceholderAlignment.baseline,
                            baseline: TextBaseline.alphabetic,
                            child: Transform.translate(
                              offset: const Offset(0, 0), // 위아래 미세 조정 (아래 참고)
                              child: Image.asset('assets/images/pokit_logo_text.png', height: 30),
                            ),
                          ),
                          const TextSpan(text: ' 에'),
                        ],
                      ),
                    ),

                    const SizedBox(height: 4),
                    // 2. 29
                    const Text('다시 오신 걸 환영해요!', style: _titleStyle),
                    const SizedBox(height: 8),
                    // 3. 16
                    const Text(
                      '이메일과 비밀번호로 로그인해 주세요.',
                      style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    // 4. 353 x 50
                    _FilledField(
                      controller: _email,
                      hint: '이메일 또는 아이디',
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    _FilledField(
                      controller: _pw,
                      hint: '비밀번호',
                      obscure: _obscure,
                      onSubmitted: (_) => _login(),
                      suffix: IconButton(
                        icon: Icon(
                          _obscure ? Icons.visibility : Icons.visibility_off,
                          color: AppColors.placeholder,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 4, top: 10),
                        child: Text(_error!,
                            style: const TextStyle(fontSize: 13, color: AppColors.error)),
                      ),
                    const SizedBox(height: 16),
                    // 5. 14
                    Row(
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _autoLogin = !_autoLogin),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 120),
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: _autoLogin ? AppColors.primary : Colors.white,
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: _autoLogin ? AppColors.primary : AppColors.line,
                                    width: 1.5,
                                  ),
                                ),
                                child: _autoLogin
                                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                                    : null,
                              ),
                              const SizedBox(width: 8),
                              const Text('자동 로그인',
                                  style: TextStyle(fontSize: 14, color: AppColors.textPrimary)),
                            ],
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () {}, // TODO: 아이디 찾기
                          child: const Text('아이디 찾기', style: TextStyle(fontSize: 14)),
                        ),
                        const Text('  |  ', style: TextStyle(fontSize: 14)),
                        GestureDetector(
                          onTap: () {}, // TODO: 비밀번호 찾기 (AUTH-04)
                          child: const Text('비밀번호 찾기', style: TextStyle(fontSize: 14)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // 6. 353 x 51
                    SizedBox(
                      height: 51,
                      child: PokitButton(
                        text: _loading ? '로그인 중...' : '로그인',
                        onPressed: _loading ? null : _login,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // 7. 16
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('계정이 없으신가요? ',
                            style: TextStyle(fontSize: 16, color: AppColors.textSecondary)),
                        GestureDetector(
                          onTap: () => Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (_) => const SignupScreen()),
                          ),
                          child: const Text(
                            '회원가입',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 로그인 화면의 회색 배경 입력창 (높이 50)
class _FilledField extends StatelessWidget {
  const _FilledField({
    required this.controller,
    required this.hint,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.suffix,
  });

  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        textAlignVertical: TextAlignVertical.center,
        cursorColor: AppColors.primary,
        style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 16, color: AppColors.placeholder),
          filled: true,
          fillColor: AppColors.fieldBg,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          suffixIcon: suffix == null
              ? null
              : Padding(padding: const EdgeInsets.only(right: 8), child: suffix),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
