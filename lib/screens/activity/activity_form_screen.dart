import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/activity_store.dart';
import '../../theme/app_colors.dart';
import '../../widgets/pokit_widgets.dart';
import '../home/home_widgets.dart';

/// 활동 기록 작성 / 수정 (initial이 있으면 수정)
class ActivityFormScreen extends StatefulWidget {
  const ActivityFormScreen({super.key, this.initialCategory, this.initial});
  final ActivityCategory? initialCategory;
  final Activity? initial;

  @override
  State<ActivityFormScreen> createState() => _ActivityFormScreenState();
}

class _ActivityFormScreenState extends State<ActivityFormScreen> {
  late final _title = TextEditingController(text: widget.initial?.title ?? '');
  late final _desc = TextEditingController(
    text: widget.initial?.description ?? '',
  );
  late ActivityCategory? _category =
      widget.initial?.category ?? widget.initialCategory;
  late bool? _inProgress = widget.initial?.inProgress;
  late DateTime _start = widget.initial?.start ?? _today();
  late DateTime _end = widget.initial?.end ?? _today();
  late final List<String> _tags = [...?widget.initial?.tags];
  late final List<AttachedFile> _files = [...?widget.initial?.files];
  late final List<String> _links = [...?widget.initial?.links];
  bool _saving = false;

  bool get _editing => widget.initial != null;

  /// 해시태그·첨부파일·링크 여러 개 (서버 미지원이면 로그인 상태에서 숨김)
  bool get _showExtras => activityExtrasSupported || !activityStore.usingServer;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  bool get _endBeforeStart => _inProgress == false && _end.isBefore(_start);

  bool get _valid =>
      _title.text.trim().isNotEmpty &&
      _category != null &&
      _inProgress != null &&
      !_endBeforeStart;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  /// X / 뒤로가기 (저장 중에는 닫지 않음)
  void _close() {
    if (_saving) return;
    Navigator.of(context).maybePop();
  }

  /// 이 화면이 아직 맨 위에 있을 때만 닫기 (두 번 닫혀서 앱이 비는 것 방지)
  void _popIfCurrent() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && route.isCurrent) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    final a = Activity(
      id:
          widget.initial?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: _title.text.trim(),
      category: _category!,
      inProgress: _inProgress!,
      start: _start,
      end: _inProgress! ? _start : _end, // 진행 중이면 서버엔 end_date null
      tags: List.of(_tags),
      description: _desc.text.trim(),
      files: List.of(_files),
      links: List.of(_links),
    );
    // TODO(백엔드): 첨부파일은 Supabase Storage에 업로드

    try {
      if (_editing) {
        await activityStore.update(a);
      } else {
        await activityStore.add(a);
      }
      if (!mounted) return;
      setState(() => _saving = false);
      _popIfCurrent(); // 활동기록 화면으로 돌아감
    } on ActivityApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack(e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack('저장하지 못했어요. 잠시 후 다시 시도해 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving, // 저장 중에는 스와이프/뒤로가기 막기
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, size: 22),
              onPressed: _saving ? null : _close,
            ),
            title: Text(_editing ? '활동 수정' : '활동 기록'),
            actions: [
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 26),
                onPressed: _saving ? null : _close,
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                _label('제목', required: true),
                _titleField(),
                const SizedBox(height: 28),
                _label('카테고리', required: true),
                _categoryChips(),
                const SizedBox(height: 28),
                _label('활동 상태', required: true),
                Row(
                  children: [
                    _statusButton('진행 중', true),
                    const SizedBox(width: 8),
                    _statusButton('완료', false),
                  ],
                ),
                const SizedBox(height: 28),
                _label('활동 기간', required: true),
                _dateRow(),
                if (_endBeforeStart)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      '종료일이 시작일보다 빨라요.',
                      style: TextStyle(fontSize: 13, color: AppColors.error),
                    ),
                  ),
                _divider(),
                _label('상세 내용'),
                if (_showExtras) ...[
                  _subLabel('해시태그'),
                  _tagRow(),
                  const SizedBox(height: 20),
                ],
                _subLabel('활동 설명'),
                TextField(
                  controller: _desc,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: 3000, // 서버 최대 3000자
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: AppColors.textPrimary,
                  ),
                  decoration: _filled('어떤 활동을 진행했는지 작성해 주세요.'),
                ),
                _divider(),
                if (_showExtras) ...[
                  _label('결과물 및 파일 첨부', bottom: 4),
                  _subLabel('이미지, PDF, PPT, DOC, ZIP 등 다양한 파일 첨부 가능'),
                  _addButton('파일 첨부하기', _pickFiles),
                  for (final f in _files) _fileCard(f),
                  const SizedBox(height: 28),
                ],
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Image.asset(
                        'assets/images/home/link_icon.png',
                        width: 18,
                        height: 18,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.link_rounded, size: 18),
                      ),
                      const SizedBox(width: 6),
                      _label('외부링크 추가', bottom: 0),
                    ],
                  ),
                ),
                _subLabel(
                  _showExtras
                      ? 'GitHub, Figma, 웹사이트, 영상 링크 등'
                      : 'GitHub, Figma, 웹사이트, 영상 링크 등 (1개)',
                ),
                if (_showExtras || _links.isEmpty)
                  _addButton('링크 추가하기', _addLink),
                for (final l in _links) _linkCard(l),
                const SizedBox(height: 40),
                SizedBox(
                  height: 51,
                  child: PokitButton(
                    text: _saving ? '저장 중...' : '저장',
                    onPressed: _valid && !_saving ? _save : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ───────── 공통 ─────────
  Widget _label(String text, {bool required = false, double bottom = 12}) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Text.rich(
        TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          children: [
            if (required)
              const TextSpan(
                text: '*',
                style: TextStyle(color: AppColors.error),
              ),
          ],
        ),
      ),
    );
  }

  Widget _subLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
    ),
  );

  Widget _divider() => Container(
    height: 6,
    margin: const EdgeInsets.symmetric(vertical: 28),
    color: const Color(0xFFF5F6F8),
  );

  InputDecoration _filled(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 15, color: AppColors.placeholder),
    filled: true,
    fillColor: AppColors.fieldBg,
    counterText: '',
    contentPadding: const EdgeInsets.all(18),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
  );

  // ───────── 제목 (353 * 47) ─────────
  Widget _titleField() {
    return SizedBox(
      height: 47,
      child: TextField(
        controller: _title,
        maxLength: 20,
        onChanged: (_) => setState(() {}),
        expands: true,
        minLines: null,
        maxLines: null,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.done,
        textAlignVertical: TextAlignVertical.center,
        style: const TextStyle(fontSize: 17, color: AppColors.textPrimary),
        decoration: _filled('활동 제목 입력').copyWith(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 18),
          hintStyle: const TextStyle(
            fontSize: 17,
            color: AppColors.placeholder,
          ),
          suffixIcon: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(
              '${_title.text.length}/20',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.placeholder,
              ),
            ),
          ),
          suffixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 0,
          ),
        ),
      ),
    );
  }

  // ───────── 카테고리 ─────────
  Widget _categoryChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final c in ActivityCategory.values)
          GestureDetector(
            onTap: () => setState(() => _category = c),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: _category == c
                    ? const Color(0xFFE8F3FF)
                    : AppColors.disabledBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AssetOrIcon(c.iconAsset, c.fallbackIcon, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    c.label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: _category == c
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: _category == c
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ───────── 상태 ─────────
  Widget _statusButton(String label, bool value) {
    final selected = _inProgress == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _inProgress = value),
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFE8F3FF) : AppColors.fieldBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  // ───────── 기간 (진행 중이면 시작일만) ─────────
  Widget _dateRow() {
    if (_inProgress == true) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _dateBox('시작', _start, (d) => _start = d),
          const SizedBox(height: 8),
          const Text(
            '진행 중인 활동은 종료일 없이 저장돼요.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: _dateBox('시작', _start, (d) => _start = d)),
        const Padding(
          padding: EdgeInsets.fromLTRB(8, 0, 8, 16),
          child: Text(
            '–',
            style: TextStyle(fontSize: 16, color: AppColors.placeholder),
          ),
        ),
        Expanded(child: _dateBox('종료', _end, (d) => _end = d)),
      ],
    );
  }

  Widget _dateBox(
    String label,
    DateTime value,
    ValueChanged<DateTime> onPicked,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () async {
            final d = await _pickDate(value);
            if (d != null) setState(() => onPicked(d));
          },
          child: Container(
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.fieldBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              formatShortDate(value),
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<DateTime?> _pickDate(DateTime initial) {
    var picked = initial;
    return showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: 300,
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(picked),
                  child: const Text(
                    '완료',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  dateOrder: DatePickerDateOrder.ymd,
                  initialDateTime: initial,
                  onDateTimeChanged: (d) =>
                      picked = DateTime(d.year, d.month, d.day),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────── 해시태그 ─────────
  Widget _tagRow() {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          GestureDetector(
            onTap: _addTag,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.line),
              ),
              child: const Icon(
                Icons.add,
                size: 22,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          for (final t in _tags)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Container(
                padding: const EdgeInsets.only(left: 14, right: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () => setState(() => _tags.remove(t)),
                      child: const Icon(
                        Icons.close,
                        size: 18,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<String?> _inputDialog({
    required String title,
    required String hint,
    TextInputType? keyboard,
  }) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: keyboard,
          decoration: InputDecoration(hintText: hint),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(c.text),
            child: const Text('추가'),
          ),
        ],
      ),
    );
  }

  Future<void> _addTag() async {
    final v = await _inputDialog(title: '해시태그 추가', hint: '예: Flutter');
    final tag = v?.trim().replaceAll('#', '').replaceAll(' ', '_') ?? '';
    if (tag.isEmpty || _tags.contains(tag)) return;
    setState(() => _tags.add(tag));
  }

  // ───────── 파일 ─────────
  Widget _addButton(String text, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.add, size: 22),
        label: Text(text),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Future<void> _pickFiles() async {
    final picked = await FilePicker.pickFiles();
    if (picked.isEmpty) return;
    setState(() {
      _files.addAll(
        picked.map(
          (f) => AttachedFile(
            name: f.name,
            size: f.lengthSync() ?? 0,
            path: f.path,
          ),
        ),
      );
    });
  }

  Widget _fileCard(AttachedFile f) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: f.isImage
                      ? const Color(0xFFE6F6FB)
                      : const Color(0xFFE6F8EF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  f.isImage
                      ? Icons.image_rounded
                      : Icons.insert_drive_file_rounded,
                  size: 28,
                  color: f.isImage
                      ? const Color(0xFF5BC6E8)
                      : AppColors.success,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      f.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.download_rounded,
                          size: 14,
                          color: AppColors.placeholder,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${f.sizeText} · ${f.ext}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _files.remove(f)),
                child: const Icon(
                  Icons.close_rounded,
                  size: 24,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const Align(
            alignment: Alignment.centerRight,
            child: Text(
              '업로드 완료!',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───────── 링크 ─────────
  Future<void> _addLink() async {
    final v =
        (await _inputDialog(
          title: '링크 추가',
          hint: 'https://',
          keyboard: TextInputType.url,
        ))?.trim() ??
        '';
    if (v.isEmpty) return;
    setState(() => _links.add(v.startsWith('http') ? v : 'https://$v'));
  }

  Widget _linkCard(String url) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.link_rounded,
            size: 24,
            color: AppColors.textPrimary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              url,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textPrimary,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _links.remove(url)),
            child: const Icon(
              Icons.close_rounded,
              size: 24,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}
