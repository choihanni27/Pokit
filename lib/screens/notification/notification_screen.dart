import 'package:flutter/material.dart';

import '../../core/notification_store.dart';
import '../../theme/app_colors.dart';

const _unreadBg = Color(0xFFF5F7FA);
const _iconBg = Color(0xFFF2F4F7);
const _subText = Color(0xFF8F8F9B);

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  @override
  void initState() {
    super.initState();
    // 화면 열 때마다 최신 알림 불러오기
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => notificationStore.load(force: true),
    );
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 22,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          '알림',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.more_horiz_rounded,
              color: AppColors.textPrimary,
            ),
            onPressed: _showMenu,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: notificationStore,
        builder: (context, _) {
          final store = notificationStore;
          final items = store.items;

          if (store.loading && items.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => store.load(force: true),
            child: items.isEmpty
                ? _EmptyView(
                    error: store.error,
                    onRetry: () => store.load(force: true),
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: items.length,
                    itemBuilder: (context, i) => _NoticeTile(
                      item: items[i],
                      canDelete: store.canDelete,
                      onTap: () async {
                        final ok = await store.markRead(items[i].id);
                        if (!ok && mounted) _snack('읽음 처리하지 못했어요.');
                        // TODO: 종류별 이동 (마감/접수 → 공모전 상세, 분석 → 분석 탭, 배지 → 마이)
                      },
                    ),
                  ),
          );
        },
      ),
    );
  }

  void _showMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.done_all_rounded),
                title: const Text('모두 읽음 처리', style: TextStyle(fontSize: 16)),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final ok = await notificationStore.markAllRead();
                  if (!ok && mounted) _snack('일부 알림을 읽음 처리하지 못했어요.');
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text('알림 설정', style: TextStyle(fontSize: 16)),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _snack('준비 중이에요.');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoticeTile extends StatelessWidget {
  const _NoticeTile({
    required this.item,
    required this.canDelete,
    required this.onTap,
  });
  final AppNotification item;
  final bool canDelete;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tile = InkWell(
      onTap: onTap,
      child: Container(
        color: item.read ? Colors.white : _unreadBg,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _NoticeIcon(type: item.type),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (item.pinned) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.push_pin_rounded,
                          size: 16,
                          color: Color(0xFFA9B4C8),
                        ),
                      ],
                      const Spacer(),
                      const SizedBox(width: 8),
                      Text(
                        formatNoticeDate(item.date),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: _subText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: _subText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    // 서버 알림은 삭제 API가 없어서 밀어서 삭제 끔
    if (!canDelete) return tile;

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: const Color(0xFFFF5A5A),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Text(
          '삭제',
          style: TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      onDismissed: (_) => notificationStore.remove(item.id),
      child: tile,
    );
  }
}

class _NoticeIcon extends StatelessWidget {
  const _NoticeIcon({required this.type});
  final NoticeType type;

  // 저장한 폴더: assets/images/alarm
  static const _dir = 'assets/images/alarm';

  (String, IconData, Color) get _spec => switch (type) {
    NoticeType.notice => (
      'icon_notify.png',
      Icons.campaign_rounded,
      const Color(0xFF7D8699),
    ),
    NoticeType.schedule => (
      'icon_calendar.png',
      Icons.event_available_rounded,
      const Color(0xFFFF5A5A),
    ),
    NoticeType.newProgram => (
      'icon_throphy.png',
      Icons.emoji_events_rounded,
      const Color(0xFFFFB020),
    ),
    NoticeType.analysis => (
      'icon_analysis.png',
      Icons.bar_chart_rounded,
      const Color(0xFF038AFE),
    ),
    NoticeType.badge => (
      'icon_badge.png',
      Icons.workspace_premium_rounded,
      const Color(0xFFFFB020),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (file, icon, color) = _spec;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: _iconBg,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Image.asset(
        '$_dir/$file',
        width: 28,
        height: 28,
        errorBuilder: (_, __, ___) => Icon(icon, size: 26, color: color),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({this.error, required this.onRetry});
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    // 당겨서 새로고침이 되도록 스크롤 가능한 ListView로 감쌈
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 180),
        Icon(
          error == null
              ? Icons.notifications_none_rounded
              : Icons.wifi_off_rounded,
          size: 48,
          color: _subText,
        ),
        const SizedBox(height: 12),
        Text(
          error ?? '새로운 알림이 없어요',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: _subText,
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: onRetry,
              child: const Text(
                '다시 시도',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
