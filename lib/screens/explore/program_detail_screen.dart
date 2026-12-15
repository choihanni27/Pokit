import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_client.dart';
import '../../theme/app_colors.dart';
import '../calendar/schedule_form_screen.dart';
import 'explore_data.dart';
import 'explore_widgets.dart';

final _urlPattern = RegExp(r'https?://\S+');

/// 공모전 상세 (RECOMMEND-02, RECOMMEND-03)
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

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  // ───────── 링크 (RECOMMEND-03) ─────────

  /// 링크 열기 (사파리)
  Future<void> _openUrl(String raw) async {
    var url = raw.trim();
    if (url.isEmpty) {
      _snack('등록된 링크가 없어요.');
      return;
    }
    if (!url.startsWith('http')) url = 'https://$url';

    final uri = Uri.tryParse(url);
    if (uri == null) {
      _snack('링크 주소가 올바르지 않아요.');
      return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) _snack('링크를 열지 못했어요.');
    } catch (e) {
      debugPrint('🧪 링크 열기 실패: $e');
      _snack('링크를 열지 못했어요.');
    }
  }

  /// 아이폰 공유 시트
  Future<void> _share() async {
    final text = p.url.isEmpty ? p.title : '${p.title}\n${p.url}';
    try {
      await SharePlus.instance.share(ShareParams(text: text, subject: p.title));
    } catch (e) {
      debugPrint('🧪 공유 실패: $e');
      _copyLink('공유 링크를 복사했어요.'); // 공유 시트가 안 뜨면 복사로 대신
    }
  }

  void _copyLink(String message) {
    if (p.url.isEmpty) {
      _snack('등록된 링크가 없어요.');
      return;
    }
    Clipboard.setData(ClipboardData(text: p.url));
    _snack(message);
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
                  onSelected: (v) {
                    if (v == 'open') _openUrl(p.url);
                    if (v == 'copy') _copyLink('링크를 복사했어요.');
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'open', child: Text('브라우저에서 열기')),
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
                    onPressed: () => _openUrl(p.url),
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
              _squareButton(Icons.ios_share_rounded, _share),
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

  /// '## ' → 굵은 소제목, http 포함 → 파란 링크 (누르면 열림)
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
    final match = _urlPattern.firstMatch(line);
    if (match == null) return Text(line, style: base);

    return GestureDetector(
      onTap: () => _openUrl(match.group(0)!),
      child: Text.rich(
        TextSpan(
          style: base,
          children: [
            TextSpan(text: line.substring(0, match.start)),
            TextSpan(
              text: match.group(0),
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF038AFE),
                decoration: TextDecoration.underline,
                decorationColor: Color(0xFF038AFE),
              ),
            ),
            TextSpan(text: line.substring(match.end)),
          ],
        ),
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
