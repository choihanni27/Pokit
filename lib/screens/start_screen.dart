import 'package:flutter/material.dart';

import '../widgets/pokit_widgets.dart';
import '../theme/app_colors.dart';
import 'login_screen.dart';
import 'signup/signup_screen.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            children: [
              const Spacer(),
              const Text(
                '기록하고, 쌓아가고, 증명하는',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Image.asset('assets/images/splash_logo.png', width: 170),
              const Spacer(),
              PokitButton(
                text: '로그인',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                ),
              ),
              const SizedBox(height: 10),
              PokitOutlineButton(
                text: '회원가입',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SignupScreen()),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () {}, // TODO: 다른 방법으로 로그인
                    child: const Text('다른 방법으로 로그인',
                        style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                  ),
                  Container(
                    width: 1,
                    height: 12,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    color: AppColors.line,
                  ),
                  GestureDetector(
                    onTap: () {}, // TODO: 계정찾기 (AUTH-04)
                    child: const Text('계정찾기',
                        style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

