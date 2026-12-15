import 'package:flutter/material.dart';

import '../../core/activity_store.dart';
import '../../theme/app_colors.dart';
import '../home/home_data.dart' show mockUserName;
import '../home/home_widgets.dart';
import 'activity_trend_screen.dart';
import 'analysis_data.dart';
import 'analysis_widgets.dart';

/// 하단 탭 "분석"
class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  bool _analyzing = true;
  Diagnosis? _diagnosis;
  final Set<int> _liked = {};

  @override
  void initState() {
    super.initState();
    _runAnalysis();
  }

  /// TODO(백엔드): Gemini API 호출 (ANALYSIS-02, 하루 횟수 제한)
  Future<void> _runAnalysis() async {
    setState(() => _analyzing = true);
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() {
      _diagnosis = buildDiagnosis(allActivities());
      _analyzing = false;
    });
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
          listenable: activityStore,
          builder: (context, _) {
            final monthList = activitiesIn(_month);
            final counts = countByCategory(monthList);
            final months = lastSixMonths(_month);
            final values = [for (final m in months) activitiesIn(m).length];

            return ListView(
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
          _sectionTitle('$mockUserName님을 위한 맞춤 AI 조언', 'AI 분석', sparkle: true),
          const SizedBox(height: 20),
          if (_analyzing)
            _loadingCard()
          else if (_diagnosis == null)
            _emptyCard()
          else
            _diagnosisCard(_diagnosis!),
        ],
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
                  color: Color(0xFF038AFE),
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

  Widget _emptyCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const Text(
        '활동을 3개 이상 기록하면\nAI 분석을 받을 수 있어요',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 16,
          height: 1.5,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _diagnosisCard(Diagnosis d) {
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
          const Text(
            '활동 진단',
            style: TextStyle(fontSize: 14, color: Color(0xFF038AFE)),
          ),
          const SizedBox(height: 6),
          Text(
            d.title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 18),
          for (final p in d.points)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.check_rounded,
                      size: 20,
                      color: Color(0xFF038AFE),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      p,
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
      ),
    );
  }

  // ───────── AI 추천 활동 ─────────
  Widget _recommendSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _sectionTitle('$mockUserName님을 위한 맞춤', 'AI 추천 활동'),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 320,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: mockAnalysisRecommend.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _recCard(i, mockAnalysisRecommend[i]),
          ),
        ),
      ],
    );
  }

  Widget _recCard(int i, RecItem r) {
    final liked = _liked.contains(i);
    return GestureDetector(
      onTap: () {}, // TODO: RECOMMEND-02 상세
      child: SizedBox(
        width: 290,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    r.poster,
                    width: 290,
                    height: 190,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 290,
                      height: 190,
                      color: const Color(0xFFE9ECF1),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: GestureDetector(
                    // TODO: BOOKMARK-01 연동
                    onTap: () => setState(
                      () => liked ? _liked.remove(i) : _liked.add(i),
                    ),
                    child: Icon(
                      liked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 30,
                      color: liked ? const Color(0xFFFF4D6A) : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final t in r.tags)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tagColors(t).$1,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        t,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: tagColors(t).$2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              r.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              r.host,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.play_arrow_rounded,
                  size: 20,
                  color: AppColors.placeholder,
                ),
                const SizedBox(width: 2),
                Text(
                  '${r.views}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _thickDivider() => Container(
    height: 8,
    margin: const EdgeInsets.symmetric(vertical: 32),
    color: const Color(0xFFF5F6F8),
  );
}
