import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/api_client.dart';
import '../../core/app_state.dart';
import 'signup_api.dart';
import 'signup_data.dart';
import 'signup_steps.dart';
import 'welcome_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _data = SignupData();
  int _step = 0;

  static const _passwordStep = 1;
  static const _verifyStep = 2;
  static const _firstProfileStep = 3; // 이름
  static const _lastStep = 7; // 도전 활동

  bool _busy = false; // 서버 요청 중
  bool _verified = false; // 이메일 인증 완료 (= 로그인됨)
  String? _signedUpEmail; // 인증메일 보낸 이메일

  SupabaseClient get _sb => Supabase.instance.client;

  // ───────── 다음 ─────────
  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    if (_busy) return;
    setState(() => _busy = true);
    try {
      int next = _step + 1;

      if (_step == _passwordStep) {
        if (!await _signUp()) return;
        // 이메일 인증이 꺼져 있으면 인증 단계 건너뜀
        if (_verified) next = _firstProfileStep;
      } else if (_step == _verifyStep) {
        if (!await _verify()) return;
      } else if (_step == _lastStep) {
        await _finish();
        return;
      }

      if (mounted) setState(() => _step = next);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ───────── 뒤로 ─────────
  Future<void> _back() async {
    FocusScope.of(context).unfocus();
    if (_busy) return;
    if (_step == 0) {
      Navigator.of(context).pop();
      return;
    }
    // 인증 끝난 뒤에는 이메일/비밀번호로 못 돌아감
    if (_step == _firstProfileStep && _verified) {
      await _confirmQuit();
      return;
    }
    setState(() => _step--);
  }

  Future<void> _confirmQuit() async {
    final quit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('회원가입을 그만둘까요?'),
        content: const Text('입력한 정보는 저장되지 않아요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('계속하기'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('그만두기'),
          ),
        ],
      ),
    );
    if (quit != true || !mounted) return;
    if (supabaseReady) await _sb.auth.signOut();
    if (mounted) Navigator.of(context).pop();
  }

  // ───────── AUTH-02: 가입 + 인증메일 ─────────
  Future<bool> _signUp() async {
    if (!supabaseReady) return true; // UI 테스트 모드
    if (_signedUpEmail == _data.email) return true; // 이미 보냄

    try {
      final res = await _sb.auth.signUp(
        email: _data.email,
        password: _data.password,
      );
      // 이미 가입된 이메일이면 identities가 빈 배열로 옴
      final identities = res.user?.identities;
      if (identities != null && identities.isEmpty) {
        _toast('이미 가입된 이메일이에요. 로그인해 주세요.');
        if (mounted) setState(() => _step = 0);
        return false;
      }
      _signedUpEmail = _data.email;
      if (res.session != null) _verified = true;
      return true;
    } on AuthException catch (e) {
      _toast(_authMessage(e));
      return false;
    } catch (_) {
      _toast('네트워크 오류가 발생했어요.');
      return false;
    }
  }

  Future<bool> _verify() async {
    if (!supabaseReady) return true;
    try {
      await _sb.auth.verifyOTP(
        type: OtpType.signup,
        email: _data.email,
        token: _data.otp,
      );
      _verified = true;
      return true;
    } on AuthException {
      _toast('인증번호가 올바르지 않거나 만료됐어요.');
      return false;
    } catch (_) {
      _toast('네트워크 오류가 발생했어요.');
      return false;
    }
  }

  Future<void> _resend() async {
    if (!supabaseReady) {
      _toast('UI 테스트 모드예요. 아무 숫자 6자리나 입력하세요.');
      return;
    }
    try {
      await _sb.auth.resend(type: OtpType.signup, email: _data.email);
      _toast('인증번호를 다시 보냈어요.');
    } on AuthException catch (e) {
      _toast(_authMessage(e));
    }
  }

  // ───────── 프로필 저장 → 환영 ─────────
  Future<void> _finish() async {
    if (supabaseReady) {
      try {
        await SignupApi.saveProfile(_data);
      } on ApiException catch (e) {
        _toast('프로필 저장에 실패했어요. ${e.message}');
        return;
      }
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => WelcomeScreen(name: _data.name)),
      (route) => false,
    );
  }

  String _authMessage(AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('already registered')) {
      return '이미 가입된 이메일이에요. 로그인해 주세요.';
    }
    if (e.statusCode == '429' || m.contains('rate limit')) {
      return '메일을 너무 자주 보냈어요. 잠시 후 다시 시도해 주세요.';
    }
    if (m.contains('password')) return '비밀번호를 다시 확인해 주세요.';
    return e.message;
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return EmailStep(data: _data, onNext: _next);
      case 1:
        return PasswordStep(data: _data, onNext: _next);
      case 2:
        return VerifyStep(data: _data, onNext: _next, onResend: _resend);
      case 3:
        return NameStep(data: _data, onNext: _next);
      case 4:
        return SchoolStep(data: _data, onNext: _next);
      case 5:
        return InterestStep(data: _data, onNext: _next);
      case 6:
        return ExperienceStep(data: _data, onNext: _next);
      default:
        return ActivityStep(data: _data, onNext: _next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0 && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 22),
            onPressed: _back,
          ),
          title: const Text('회원가입'),
        ),
        body: Stack(
          children: [
            SafeArea(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: KeyedSubtree(key: ValueKey(_step), child: _buildStep()),
              ),
            ),
            if (_busy) ...[
              const ModalBarrier(dismissible: false, color: Colors.black12),
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        ),
      ),
    );
  }
}
