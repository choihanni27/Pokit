import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../theme/app_colors.dart';
import '../calendar/schedule_form_screen.dart';
import 'explore_data.dart';
import 'explore_widgets.dart';

/// 공모전 상세 (RECOMMEND-02)
class ProgramDetailScreen extends StatefulWidget {
  const ProgramDetailScreen({super.key, required this.program});
  final Program program;

  @override
  State<ProgramDetailScreen> createState() => _ProgramDetailScreenState();
}

class _ProgramDetailScreenState extends State<ProgramDetailScreen> {
  late Program _p = widget.program;
  bool _loading = false;
  String? _error;

  Program get p => _p;

  @override
  void initState() {
    super.initState();
    if (useServerContests && _p.fromServer) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await ContestApi.detail(_p.id);
      if (mounted) setState(() => _p = detail);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiException ? e.message : '상세 정보를 불러오지 못했어요.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// TODO: url_launcher로 원문 열기 (RECOMMEND-03)
  void _copyLink(String message) {
    if (p.url.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('등록된 링크가 없어요.')));
      return;
    }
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
        bottom: _loading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _poster(),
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
                  onSelected: (_) => _copyLink('링크를 복사했어요.'),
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
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  TextButton(onPressed: _load, child: const Text('다시 시도')),
                  const SizedBox(height: 16),
                ],
                _title('대회설명'),
                const SizedBox(height: 10),
                Text(
                  p.description.isNotEmpty
                      ? p.description
                      : _loading
                      ? '불러오는 중...'
                      : '등록된 설명이 없어요. 아래 공식 공고에서 자세한 내용을 확인해 주세요.',
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.6,
                    color: p.description.isNotEmpty
                        ? AppColors.textDark
                        : AppColors.textSecondary,
                  ),
                ),
                if (p.info.isNotEmpty) ...[
                  const SizedBox(height: 36),
                  _title('핵심정보'),
                  const SizedBox(height: 16),
                  for (var i = 0; i < p.info.length; i++)
                    _section(i + 1, p.info[i]),
                ],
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
                    onPressed: () => _copyLink('지원 링크를 복사했어요. 브라우저에 붙여넣어 주세요.'),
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
                () => _copyLink('공유 링크를 복사했어요.'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 포스터: 서버 이미지(http) 또는 asset
  Widget _poster() {
    final placeholder = Container(height: 480, color: const Color(0xFFE9ECF1));
    if (p.poster.isEmpty) return placeholder;
    if (p.poster.startsWith('http')) {
      return Image.network(
        p.poster,
        width: double.infinity,
        fit: BoxFit.fitWidth,
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : Container(
                height: 480,
                color: const Color(0xFFE9ECF1),
                alignment: Alignment.center,
                child: const CircularProgressIndicator(strokeWidth: 2),
              ),
        errorBuilder: (_, __, ___) => placeholder,
      );
    }
    return Image.asset(
      p.poster,
      width: double.infinity,
      fit: BoxFit.fitWidth,
      errorBuilder: (_, __, ___) => placeholder,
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
