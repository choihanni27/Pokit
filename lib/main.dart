import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const bool stayOnSplash = true;

void main() {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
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
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}

// ───────── 스플래시 화면 ─────────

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
    if (!stayOnSplash) _start(); // 고정 모드면 다음 화면으로 안 넘어감
  }

  Future<void> _start() async {
    // 초기화와 최소 표시 시간(1.5초)을 동시에 진행
    final results = await Future.wait([
      _initSupabase(),
      Future.delayed(const Duration(milliseconds: 1500)),
    ]);
    final supabaseReady = results[0] as bool;

    // 첫 화면 결정 (AUTH-05 자동 로그인)
    Widget next = const StartScreen();
    if (supabaseReady) {
      final session = Supabase.instance.client.auth.currentSession;
      // TODO: 온보딩(프로필, 희망 직무)을 다 끝냈는지 확인하고 남은 단계로 보내기
      if (session != null) next = const HomeScreen();
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => next),
    );
  }

  Future<bool> _initSupabase() async {
    try {
      await dotenv.load(fileName: '.env');
      final url = dotenv.env['SUPABASE_URL'] ?? '';
      final key = dotenv.env['SUPABASE_ANON_KEY'] ?? '';

      if (url.isEmpty || key.isEmpty) {
        debugPrint('⚠️ .env에 Supabase 값이 없어서 Supabase 없이 실행합니다.');
        return false;
      }
      await Supabase.initialize(url: url, anonKey: key);
      return true;
    } catch (e) {
      debugPrint('⚠️ .env를 불러오지 못해서 Supabase 없이 실행합니다: $e');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Image.asset(
          'assets/images/splash_logo.png',
          width: 140, // ← 이 숫자로 로고 크기 조절
        ),
      ),
    );
  }
}

// ───────── 임시 화면 (나중에 실제 화면으로 교체) ─────────

class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('시작 화면')),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('홈 화면')),
    );
  }
}
