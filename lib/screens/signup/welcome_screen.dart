import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/pokit_widgets.dart';
import '../home_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    // 설명글: Pretendard Medium 16, #8F8F9B
    const descStyle = TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      height: 1.5,
      color: Color(0xFF8F8F9B),
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 353,
            child: Column(
              children: [
                const Spacer(flex: 3),

                // 환영 문구: Pretendard SemiBold 35 + 글씨 로고 91x29
                Padding(
                  padding: const EdgeInsets.only(top:70),
                child: Text.rich(
                  TextSpan(
                    style: const TextStyle(
                      fontSize: 35,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                      color: AppColors.textPrimary,
                    ),
                    children: [
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: Transform.translate(
                          offset: const Offset(0, 0), // 위아래 미세 조정
                          child: Image.asset(
                            'assets/images/pokit_logo_text.png',
                            width: 91,
                            height: 29,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const TextSpan(text: '에 오신 걸\n환영해요!'),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                ),

                const SizedBox(height: 0),

                // 캐릭터 160x160
                Image.asset(
                  'assets/images/character_nonebg.png',
                  width: 230,
                  height: 230,
                  fit: BoxFit.contain,
                ),

                const SizedBox(height: 90),

                // 설명글
                Text(
                  '$name님을 위한\n맞춤 활동을 추천해 드릴게요',
                  textAlign: TextAlign.center,
                  style: descStyle,
                ),
                const SizedBox(height: 10),
                const Text(
                  '관심 분야와 경험을 바탕으로\n새로운 기회를 찾아보세요',
                  textAlign: TextAlign.center,
                  style: descStyle,
                ),

                const Spacer(flex: 4),

                // 버튼 353 x 51
                SizedBox(
                  height: 51,
                  child: PokitButton(
                    text: '홈으로 이동',
                    onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const HomeScreen()),
                      (route) => false,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
