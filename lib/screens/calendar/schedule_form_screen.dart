import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/schedule_store.dart';
import '../../theme/app_colors.dart';
import '../../widgets/pokit_widgets.dart';
import '../explore/explore_data.dart';
import '../explore/explore_widgets.dart';

/// 일정 추가 (CALENDAR-01)
class ScheduleFormScreen extends StatefulWidget {
  const ScheduleFormScreen({super.key, this.program, this.initialDate});

  /// 공모전에서 들어오면 위에 공모전 카드 표시
  final Program? program;

  /// 달력에서 들어오면 선택한 날짜
  final DateTime? initialDate;

  @override
  State<ScheduleFormScreen> createState() => _ScheduleFormScreenState();
}

class _ScheduleFormScreenState extends State<ScheduleFormScreen> {
  static const _alarmOptions = ['없음', '1시간 전', '1일전', '2일전', '1주전'];

  final _title = TextEditingController();
  final _place = TextEditingController();
  final _memo = TextEditingController();
  bool _allDay = false;
  late DateTime _start;
  late DateTime _end;
  String _alarm = '없음';
  bool _tried = false; // 완료 한 번 눌렀는지 (에러 표시용)

  @override
  void initState() {
    super.initState();
    final base = dateOnly(
      widget.initialDate ?? widget.program?.deadline ?? DateTime.now(),
    );
    _start = base.add(const Duration(hours: 11));
    _end = base.add(const Duration(hours: 12));
    _place.text = widget.program?.place ?? '';
  }

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    _memo.dispose();
    super.dispose();
  }

  bool get _titleEmpty => _title.text.trim().isEmpty;
  bool get _endBeforeStart => _allDay
      ? dateOnly(_end).isBefore(dateOnly(_start))
      : _end.isBefore(_start);

  void _save() {
    setState(() => _tried = true);
    if (_titleEmpty || _endBeforeStart) return;

    scheduleStore.add(
      Schedule(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: _title.text.trim(),
        programId: widget.program?.id,
        category: widget.program?.category,
        allDay: _allDay,
        start: _allDay ? dateOnly(_start) : _start,
        end: _allDay ? dateOnly(_end) : _end,
        place: _place.text.trim(),
        memo: _memo.text.trim(),
        alarm: _alarm,
      ),
    );
    // TODO: 기기 캘린더 연동 + 알람 예약 (CALENDAR-01)
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(const SnackBar(content: Text('캘린더에 추가했어요.')));
  }

  // ───────── 날짜/시간 선택 ─────────
  Future<DateTime?> _picker(DateTime initial, CupertinoDatePickerMode mode) {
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
                  mode: mode,
                  dateOrder: DatePickerDateOrder.ymd,
                  initialDateTime: initial,
                  onDateTimeChanged: (d) => picked = d,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate(bool isStart) async {
    final cur = isStart ? _start : _end;
    final d = await _picker(cur, CupertinoDatePickerMode.date);
    if (d == null) return;
    final next = DateTime(d.year, d.month, d.day, cur.hour, cur.minute);
    _apply(isStart, next);
  }

  Future<void> _pickTime(bool isStart) async {
    final cur = isStart ? _start : _end;
    final t = await _picker(cur, CupertinoDatePickerMode.time);
    if (t == null) return;
    final next = DateTime(cur.year, cur.month, cur.day, t.hour, t.minute);
    _apply(isStart, next);
  }

  void _apply(bool isStart, DateTime value) {
    setState(() {
      if (isStart) {
        // 시작을 종료보다 뒤로 옮기면 종료도 1시간 뒤로 같이 이동
        if (!value.isBefore(_end)) _end = value.add(const Duration(hours: 1));
        _start = value;
      } else {
        _end = value;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.program;
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 22),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text(
            '일정 추가',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              if (p != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F6F8),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TagPill(p.category, small: true),
                      const SizedBox(height: 10),
                      Text(
                        p.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              // 제목
              TextField(
                controller: _title,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textPrimary,
                ),
                decoration: _outlined(p?.title ?? '일정 제목을 입력하세요'),
              ),
              if (_tried && _titleEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    '제목을 기입해주세요.',
                    style: TextStyle(fontSize: 14, color: AppColors.error),
                  ),
                ),
              const SizedBox(height: 20),
              // 하루종일
              Row(
                children: [
                  const Text(
                    '하루종일',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  CupertinoSwitch(
                    value: _allDay,
                    activeTrackColor: AppColors.primary,
                    onChanged: (v) => setState(() => _allDay = v),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 20),
              _dateTimeRow('시작', true),
              const SizedBox(height: 12),
              _dateTimeRow('종료', false),
              if (_tried && _endBeforeStart)
                const Padding(
                  padding: EdgeInsets.only(top: 8, left: 72),
                  child: Text(
                    '종료가 시작보다 빨라요.',
                    style: TextStyle(fontSize: 14, color: AppColors.error),
                  ),
                ),
              const SizedBox(height: 12),
              // 장소
              Row(
                children: [
                  const SizedBox(
                    width: 72,
                    child: Text(
                      '장소',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _place,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textDark,
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: '장소 입력',
                        hintStyle: TextStyle(
                          fontSize: 15,
                          color: AppColors.placeholder,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // 메모
              TextField(
                controller: _memo,
                minLines: 3,
                maxLines: 5,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: AppColors.textPrimary,
                ),
                decoration: _outlined('일정에 대한 추가 설명을 입력하세요.'),
              ),
              const SizedBox(height: 24),
              // 알람
              Row(
                children: [
                  const Text(
                    '알람',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  PopupMenuButton<String>(
                    onSelected: (v) => setState(() => _alarm = v),
                    color: Colors.white,
                    surfaceTintColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    itemBuilder: (_) => [
                      for (final o in _alarmOptions)
                        PopupMenuItem<String>(
                          value: o,
                          height: 40,
                          child: SizedBox(
                            width: 110,
                            child: Row(
                              children: [
                                Text(o, style: const TextStyle(fontSize: 15)),
                                const Spacer(),
                                if (o == _alarm)
                                  const Icon(Icons.check_rounded, size: 18),
                              ],
                            ),
                          ),
                        ),
                    ],
                    child: Row(
                      children: [
                        Text(
                          _alarm,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.placeholder,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.unfold_more_rounded,
                          size: 22,
                          color: AppColors.placeholder,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 48),
              SizedBox(
                height: 51,
                child: PokitButton(text: '완료', onPressed: _save),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _outlined(String hint) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 15, color: AppColors.placeholder),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.primary),
      ),
    );
  }

  Widget _dateTimeRow(String label, bool isStart) {
    final value = isStart ? _start : _end;
    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Expanded(child: _box(dotDate(value), () => _pickDate(isStart))),
        if (!_allDay) ...[
          const SizedBox(width: 12),
          Expanded(child: _box(amPm(value), () => _pickTime(isStart))),
        ],
      ],
    );
  }

  Widget _box(String text, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.fieldBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 16, color: AppColors.textDark),
        ),
      ),
    );
  }
}
