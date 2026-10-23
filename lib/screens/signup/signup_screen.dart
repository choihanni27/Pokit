import 'package:flutter/material.dart';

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
  static const _stepCount = 7;

  void _next() {
    FocusScope.of(context).unfocus();
    if (_step < _stepCount - 1) {
      setState(() => _step++);
    } else {
      _finish();
    }
  }

  void _back() {
    FocusScope.of(context).unfocus();
    if (_step == 0) {
      Navigator.of(context).pop();
    } else {
      setState(() => _step--);
    }
  }

  Future<void> _finish() async {
    // TODO(백엔드 연결): supabaseReady일 때
    // 1) auth.signUp(email: _data.email, password: _data.password)
    // 2) profiles 테이블에 _data.toProfileJson() 저장
    debugPrint('회원가입 데이터: ${_data.email} / ${_data.toProfileJson()}');
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => WelcomeScreen(name: _data.name)),
          (route) => false,
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return EmailStep(data: _data, onNext: _next);
      case 1:
        return PasswordStep(data: _data, onNext: _next);
      case 2:
        return NameStep(data: _data, onNext: _next);
      case 3:
        return SchoolStep(data: _data, onNext: _next);
      case 4:
        return InterestStep(data: _data, onNext: _next);
      case 5:
        return ExperienceStep(data: _data, onNext: _next);
      default:
        return ActivityStep(data: _data, onNext: _next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0,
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
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: KeyedSubtree(key: ValueKey(_step), child: _buildStep()),
          ),
        ),
      ),
    );
  }
}
