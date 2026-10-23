import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/pokit_widgets.dart';
import '../home_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    const descStyle = TextStyle(fontSize: 16, height: 1.6, color: AppColors.textSecondary);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            children: [
              const Spacer(flex: 3),
              const Text(
                'Pokit에 오신 걸\n환영해요!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.4),
              ),
              const SizedBox(height: 20),
              Text('$name님을 위한\n맞춤 활동을 추천해 드릴게요',
                  textAlign: TextAlign.center, style: descStyle),
              const SizedBox(height: 12),
              const Text('관심 분야와 경험을 바탕으로\n새로운 기회를 찾아보세요',
                  textAlign: TextAlign.center, style: descStyle),
              const Spacer(flex: 2),
              PokitButton(
                text: '홈으로 이동',
                onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                      (route) => false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
