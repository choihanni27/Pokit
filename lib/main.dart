import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_state.dart';
import 'screens/home_screen.dart';
import 'screens/start_screen.dart';
import 'theme/app_colors.dart';

// 미리보기용 import
import 'screens/login_screen.dart';
import 'screens/signup/signup_screen.dart';
import 'screens/signup/signup_steps.dart';
import 'screens/signup/signup_data.dart';
import 'screens/signup/welcome_screen.dart';
import 'screens/analysis/analysis_screen.dart';

/// 로고 조정할 때만 true (스플래시에서 멈춤)
const bool stayOnSplash = false;

/// 지금 수정 중인 화면 (null이면 원래대로 스플래시부터)
final Widget? previewScreen = const HomeScreen();

/// signup_steps.dart 화면을 단독으로 띄울 때 쓰는 껍데기
Widget stepPreview(Widget step) => Scaffold(
  appBar: AppBar(title: const Text('회원가입')),
  body: SafeArea(child: step),
);

void main() {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  if (previewScreen == null) {
    FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  }
  runApp(const PokitApp());
}

class PokitApp extends StatelessWidget {
  const PokitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pokit',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Pretendard',
        fontFamilyFallback: const ['Apple Color Emoji'],
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          surface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          foregroundColor: AppColors.textPrimary,
          titleTextStyle: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      home: previewScreen ?? const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    FlutterNativeSplash.remove();
    if (!stayOnSplash) _start();
  }

  Future<void> _start() async {
    await Future.wait([
      _initSupabase(),
      Future.delayed(const Duration(milliseconds: 1500)),
    ]);
    if (!mounted) return;

    // AUTH-05 자동 로그인
    // TODO: 온보딩(프로필, 희망 직무) 완료 여부 확인 후 남은 단계로 보내기
    final hasSession =
        supabaseReady && Supabase.instance.client.auth.currentSession != null;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => hasSession ? const HomeScreen() : const StartScreen(),
      ),
    );
  }

  Future<void> _initSupabase() async {
    try {
      await dotenv.load(fileName: '.env');
      final url = dotenv.env['SUPABASE_URL'] ?? '';
      final key = dotenv.env['SUPABASE_ANON_KEY'] ?? '';
      if (url.isEmpty || key.isEmpty) {
        debugPrint('⚠️ .env에 Supabase 값이 없어서 Supabase 없이 실행합니다.');
        return;
      }
      await Supabase.initialize(url: url, anonKey: key);
      supabaseReady = true;
    } catch (e) {
      debugPrint('⚠️ .env를 불러오지 못해서 Supabase 없이 실행합니다: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Image.asset('assets/images/splash_logo.png', width: 140),
      ),
    );
  }
}
