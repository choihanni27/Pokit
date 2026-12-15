import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';
import '../calendar/schedule_form_screen.dart';
import 'explore_data.dart';
import 'explore_widgets.dart';

/// 공모전 상세 (RECOMMEND-02)
class ProgramDetailScreen extends StatelessWidget {
  const ProgramDetailScreen({super.key, required this.program});
  final Program program;

  Program get p => program;

  /// TODO: url_launcher로 원문 열기 (RECOMMEND-03)
  void _copyLink(BuildContext context, String message) {
    Clipboard.setData(ClipboardData(text: p.url));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 22),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded, size: 28),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Image.asset(
            p.poster,
            width: double.infinity,
            fit: BoxFit.fitWidth,
            errorBuilder: (_, __, ___) =>
                Container(height: 480, color: const Color(0xFFE9ECF1)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 8, 0),
            child: Row(
              children: [
                Wrap(
                  spacing: 6,
                  children: [for (final t in p.tags) TagPill(t)],
                ),
                const Spacer(),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded, size: 26),
                  color: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  onSelected: (_) => _copyLink(context, '링크를 복사했어요.'),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'copy', child: Text('링크 복사')),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                _infoBox(),
                const SizedBox(height: 24),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 28),
                _title('대회설명'),
                const SizedBox(height: 10),
                Text(
                  p.description,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.6,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 36),
                _title('핵심정보'),
                const SizedBox(height: 16),
                for (var i = 0; i < p.info.length; i++)
                  _section(i + 1, p.info[i]),
                if (p.notes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  for (final n in p.notes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        n,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () =>
                        _copyLink(context, '지원 링크를 복사했어요. 브라우저에 붙여넣어 주세요.'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '지원하기',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.north_east_rounded, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _squareButton(
                Icons.calendar_today_outlined,
                () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ScheduleFormScreen(program: p),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _squareButton(
                Icons.ios_share_rounded,
                () => _copyLink(context, '공유 링크를 복사했어요.'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoBox() {
    Widget row(String label, String value) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6F8),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row('주최/주관', p.organizer),
          const SizedBox(height: 18),
          row('접수기간', p.periodText),
        ],
      ),
    );
  }

  Widget _title(String t) => Text(
    t,
    style: const TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
  );

  Widget _section(int n, InfoSection s) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFF038AFE),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$n',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                s.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final line in s.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _line(line),
            ),
        ],
      ),
    );
  }

  /// '## ' → 굵은 소제목, http 포함 → 파란 링크
  Widget _line(String line) {
    const base = TextStyle(
      fontSize: 16,
      height: 1.5,
      color: AppColors.textDark,
    );
    if (line.startsWith('## ')) {
      return Text(
        line.substring(3),
        style: base.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      );
    }
    final i = line.indexOf('http');
    if (i < 0) return Text(line, style: base);
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: line.substring(0, i)),
          TextSpan(
            text: line.substring(i),
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xFF038AFE),
              decoration: TextDecoration.underline,
              decorationColor: Color(0xFF038AFE),
            ),
          ),
        ],
      ),
    );
  }

  Widget _squareButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: 24, color: AppColors.textPrimary),
      ),
    );
  }
}
