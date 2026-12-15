import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/profile_store.dart';
import '../../theme/app_colors.dart';
import '../../widgets/pokit_widgets.dart';

/// 희망 직무 설정 (PROFILE-04)
/// 저장하면 Navigator.pop(true)
class JobSettingScreen extends StatefulWidget {
  const JobSettingScreen({super.key});

  @override
  State<JobSettingScreen> createState() => _JobSettingScreenState();
}

class _JobSettingScreenState extends State<JobSettingScreen> {
  List<JobOption> _jobs = [];
  int? _selected;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (profileStore.profile == null) await profileStore.load();
      final jobs = await profileStore.loadJobs();
      if (!mounted) return;
      setState(() {
        _jobs = jobs;
        _selected ??= profileStore.profile?.jobId;
        if (profileStore.profile == null) {
          _error = '프로필 정보가 없어요.\n회원가입 온보딩을 먼저 완료해 주세요.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error = e is ApiException ? e.message : '직무 목록을 불러오지 못했어요.',
      );
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final id = _selected;
    if (id == null) return;
    final job = _jobs.firstWhere((j) => j.id == id);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _saving = true);
    try {
      await profileStore.updateJob(job);
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text("희망 직무를 '${job.name}'(으)로 저장했어요.")),
        );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              e is ApiException ? e.message : '저장하지 못했어요. 잠시 후 다시 시도해 주세요.',
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSave =
        !_loading &&
        !_saving &&
        _selected != null &&
        profileStore.profile != null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 22),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        title: const Text(
          '희망 직무 설정',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: _body(),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: SizedBox(
            height: 51,
            child: PokitButton(
              text: _saving ? '저장 중...' : '저장',
              onPressed: canSave ? _save : null,
            ),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _load,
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
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const Text(
          '어떤 개발자가 되고 싶나요?',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          '선택한 직무를 기준으로 AI가 활동을 분석하고\n맞춤 활동을 추천해 드려요.',
          style: TextStyle(
            fontSize: 15,
            height: 1.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 28),
        for (final job in _jobs) _jobTile(job),
      ],
    );
  }

  Widget _jobTile(JobOption job) {
    final selected = _selected == job.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => setState(() => _selected = job.id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFE8F3FF) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  job.name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? AppColors.primary : AppColors.textPrimary,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 22,
                  color: AppColors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
