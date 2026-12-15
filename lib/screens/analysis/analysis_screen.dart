import 'package:flutter/material.dart';

import '../../core/activity_store.dart';
import '../../core/api_client.dart';
import '../../core/profile_store.dart';
import '../../theme/app_colors.dart';
import '../activity/activity_form_screen.dart';
import '../explore/explore_data.dart' show exploreStore, recommendPrograms;
import '../explore/explore_widgets.dart' show ProgramCard;
import '../home/home_widgets.dart';
import 'activity_trend_screen.dart';
import 'analysis_api.dart';
import 'analysis_data.dart';
import 'analysis_widgets.dart';
import '../my/job_setting_screen.dart';
import '../my/job_setting_screen.dart';

const _blue = Color(0xFF038AFE);
const _red = Color(0xFFFF5A5A);

/// 하단 탭 "분석"
class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  // AI 분석 상태
  bool _loadingResult = true; // GET /analysis/me 불러오는 중
  bool _analyzing = false; // POST /analysis 응답 기다리는 중
  bool _needsSetup = false; // 409: 희망 직무 or 활동 없음
  String? _error;
  AnalysisResult? _result;

  @override
  void initState() {
    super.initState();
    exploreStore.load(); // 추천 공고 (이미 불러왔으면 건너뜀)
    if (api.isLoggedIn) {
      _loadAnalysis();
    } else {
      _loadingResult = false;
    }
  }

  /// 최근 분석 결과 불러오기 (ANALYSIS-05)
  Future<void> _loadAnalysis() async {
    try {
      final r = await AnalysisApi.fetchLatest();
      if (mounted) setState(() => _result = r); // null이면 빈 상태
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loadingResult = false);
    }
  }

  /// 당겨서 새로고침: 분석 결과 + 추천 공고
  Future<void> _refresh() async {
    setState(() => _error = null);
    await Future.wait([
      if (api.isLoggedIn) _loadAnalysis(),
      exploreStore.load(force: true),
    ]);
  }

  /// AI 분석 실행 (ANALYSIS-02) - 본문 없이 호출
  Future<void> _runAnalysis() async {
    if (_analyzing) return;
    setState(() {
      _analyzing = true;
      _needsSetup = false;
      _error = null;
    });
    try {
      final r = await AnalysisApi.create();
      if (mounted) setState(() => _result = r);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.statusCode == 409) {
          _needsSetup = true;
        } else {
          _error = e.message;
        }
      });
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  Future<void> _pickMonth() async {
    final now = DateTime.now();
    final options = [
      for (var i = 0; i < 12; i++) DateTime(now.year, now.month - i),
    ];
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: 360,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 12),
            children: [
              for (final m in options)
                ListTile(
                  title: Text(
                    monthTitle(m),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: sameMonth(m, _month)
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: sameMonth(m, _month)
                          ? AppColors.primary
                          : AppColors.textPrimary,
                    ),
                  ),
                  trailing: sameMonth(m, _month)
                      ? const Icon(
                          Icons.check_rounded,
                          color: AppColors.primary,
                        )
                      : null,
                  onTap: () => Navigator.of(ctx).pop(m),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) setState(() => _month = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            activityStore,
            exploreStore,
            profileStore,
          ]),
          builder: (context, _) {
            final monthList = activitiesIn(_month);
            final counts = countByCategory(monthList);
            final months = lastSixMonths(_month);
            final values = [for (final m in months) activitiesIn(m).length];

            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 40),
                children: [
                  _header(),
                  _monthButton(),
                  const SizedBox(height: 20),
                  _donutSection(counts),
                  const SizedBox(height: 28),
                  _ratioBars(counts, monthList.length),
                  _thickDivider(),
                  _trendSection(months, values),
                  _thickDivider(),
                  _aiSection(),
                  _thickDivider(),
                  _recommendSection(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ───────── 상단 ─────────
  Widget _header() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Text(
        '분석',
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _monthButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Align(
        alignment: Alignment.centerLeft,
        child: GestureDetector(
          onTap: _pickMonth,
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.fieldBg,
              borderRadius: BorderRadius.circular(19),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  monthTitle(_month),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: AppColors.textPrimary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ───────── 도넛 + 범례 ─────────
  Widget _donutSection(Map<ActivityCategory, int> counts) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          DonutChart(counts: counts),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final c in categoryOrder)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: categoryColor(c),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        c.label,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }

  // ───────── 비율 막대 ─────────
  Widget _ratioBars(Map<ActivityCategory, int> counts, int total) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          for (final c in categoryOrder)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                children: [
                  SizedBox(
                    width: 84,
                    child: Text(
                      c.label,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: Stack(
                        children: [
                          Container(height: 10, color: const Color(0xFFF2F4F7)),
                          FractionallySizedBox(
                            widthFactor: total == 0
                                ? 0
                                : (counts[c] ?? 0) / total,
                            child: Container(
                              height: 10,
                              decoration: BoxDecoration(
                                color: categoryColor(c),
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 60,
                    child: Text(
                      total == 0
                          ? '0%'
                          : '${((counts[c] ?? 0) / total * 100).round()}%',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ───────── 최근 6개월 ─────────
  Widget _trendSection(List<DateTime> months, List<int> values) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '최근 6개월 활동 변화',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ActivityTrendScreen(month: _month),
                  ),
                ),
                child: const Row(
                  children: [
                    Text(
                      '더 보기',
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          MonthlyBarChart(
            months: months,
            values: values,
            selectedIndex: months.length - 1,
            onTap: (i) => setState(() => _month = months[i]),
          ),
        ],
      ),
    );
  }

  // ───────── AI 분석 ─────────
  Widget _sparkle({double size = 22}) => AssetOrIcon(
    'assets/images/analysis/icon_sparkle.png',
    Icons.auto_awesome,
    size: size,
  );

  Widget _sectionTitle(String small, String big, {bool sparkle = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          small,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Text(
              big,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (sparkle) ...[const SizedBox(width: 6), _sparkle()],
          ],
        ),
      ],
    );
  }

  Widget _aiSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            '${profileStore.callName}님을 위한 맞춤 AI 조언',
            'AI 분석',
            sparkle: true,
          ),
          const SizedBox(height: 20),
          ..._aiContent(),
        ],
      ),
    );
  }

  List<Widget> _aiContent() {
    // 로그인 안 됨 (Supabase 미연결 포함)
    if (!api.isLoggedIn) {
      return [_messageCard('로그인하면 AI가 내 활동을\n분석해 드려요.')];
    }
    // 최근 결과 불러오는 중
    if (_loadingResult) return [_fetchingCard()];

    return [
      if (_analyzing)
        _loadingCard()
      else if (_result == null)
        _messageCard('아직 분석 결과가 없어요.\n희망 직무와 활동 기록을 바탕으로\n강점과 부족한 점을 알려 드릴게요.')
      else
        _resultCard(_result!),
      if (_needsSetup) ...[const SizedBox(height: 12), _setupGuide()],
      if (_error != null) ...[
        const SizedBox(height: 12),
        Text(_error!, style: const TextStyle(fontSize: 14, color: _red)),
      ],
      const SizedBox(height: 16),
      _analyzeButton(),
    ];
  }

  Widget _fetchingCard() {
    return Container(
      height: 140,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const SizedBox(
        width: 26,
        height: 26,
        child: CircularProgressIndicator(strokeWidth: 2.5, color: _blue),
      ),
    );
  }

  Widget _loadingCard() {
    return Container(
      height: 230,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDDE8F7)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE3ECFF), Color(0xFFF1EEFF), Colors.white],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _sparkle(size: 24),
              const SizedBox(width: 8),
              const Text(
                'AI 분석중...',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: _blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            '활동 기록을 분석하고 있어요',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            '등록한 개발 경험을 바탕으로\n맞춤 조언을 준비하고 있어요.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: AppColors.placeholder,
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageCard(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 16,
          height: 1.5,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _resultCard(AnalysisResult r) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 26),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('활동 진단', style: TextStyle(fontSize: 14, color: _blue)),
              if (r.isStale) ...[const SizedBox(width: 8), _staleBadge()],
              const Spacer(),
              if (r.analyzedAt != null)
                Text(
                  _fmtDate(r.analyzedAt!),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '활동 ${r.activityCount}개를 바탕으로 분석했어요',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          if (r.feedback.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              r.feedback,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: AppColors.textDark,
              ),
            ),
          ],
          if (r.strengths.isNotEmpty) ...[
            const SizedBox(height: 20),
            _label('강점'),
            for (final s in r.strengths)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(Icons.check_rounded, size: 20, color: _blue),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (r.weaknesses.isNotEmpty) ...[
            const SizedBox(height: 10),
            _label('부족한 영역'),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final w in r.weaknesses)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEFEF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      w,
                      style: const TextStyle(fontSize: 14, color: _red),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),
  );

  Widget _staleBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: const Color(0xFFFFEFE5),
      borderRadius: BorderRadius.circular(6),
    ),
    child: const Text(
      '재분석 필요',
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Color(0xFFFF7A2F),
      ),
    ),
  );

  /// 409 안내: 희망 직무 설정 / 활동 등록
  Widget _setupGuide() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '분석하려면 희망 직무와 활동 1개 이상이 필요해요.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _guideButton('희망 직무 설정', () async {
                  final saved = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => const JobSettingScreen()),
                  );
                  if (saved == true && mounted)
                    setState(() => _needsSetup = false);
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _guideButton('활동 기록하기', () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ActivityFormScreen(),
                    ),
                  );
                  if (mounted) setState(() => _needsSetup = false);
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _guideButton(String text, VoidCallback onTap) {
    return SizedBox(
      height: 44,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _analyzeButton() {
    return SizedBox(
      width: double.infinity,
      height: 51,
      child: FilledButton(
        onPressed: _analyzing ? null : _runAnalysis, // 응답 올 때까지 비활성화
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          disabledBackgroundColor: const Color(0xFFD9DDE3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          _analyzing
              ? '분석 중...'
              : _result == null
              ? 'AI 분석하기'
              : '다시 분석하기',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  String _fmtDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}.${two(d.month)}.${two(d.day)}';
  }

  // ───────── AI 추천 활동 (서버 추천 → 없으면 모집 중 공고) ─────────
  Widget _recommendSection() {
    final list = recommendPrograms.take(10).toList();

    Widget body;
    if (exploreStore.loading && list.isEmpty) {
      // 불러오는 중: 회색 카드 2개
      body = ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: 2,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, __) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _skeleton(width: 290, height: 190, radius: 12),
            const SizedBox(height: 14),
            _skeleton(width: 200, height: 18, radius: 4),
            const SizedBox(height: 8),
            _skeleton(width: 120, height: 14, radius: 4),
          ],
        ),
      );
    } else if (list.isEmpty) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              exploreStore.error ?? '지금 추천할 활동이 없어요',
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textSecondary,
              ),
            ),
            if (exploreStore.error != null) ...[
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => exploreStore.load(force: true),
                child: const Text(
                  '다시 시도',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    } else {
      body = ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) => ProgramCard(list[i]), // 탭하면 상세, 하트는 찜 공유
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _sectionTitle('${profileStore.callName}님을 위한 맞춤', 'AI 추천 활동'),
        ),
        const SizedBox(height: 18),
        SizedBox(height: 320, child: body),
      ],
    );
  }

  Widget _skeleton({
    required double width,
    required double height,
    double radius = 8,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget _thickDivider() => Container(
    height: 8,
    margin: const EdgeInsets.symmetric(vertical: 32),
    color: const Color(0xFFF5F6F8),
  );
}
