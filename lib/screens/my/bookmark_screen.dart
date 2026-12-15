import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../theme/app_colors.dart';
import '../explore/explore_data.dart';
import '../explore/explore_widgets.dart';

const _red = Color(0xFFFF4D4D);
const _heart = Color(0xFFFF5A5A);

/// 찜한 활동 (BOOKMARK-02)
class BookmarkScreen extends StatefulWidget {
  const BookmarkScreen({super.key});

  @override
  State<BookmarkScreen> createState() => _BookmarkScreenState();
}

class _BookmarkScreenState extends State<BookmarkScreen> {
  bool _loading = false;

  bool get _server => useServerContests && api.isLoggedIn;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  /// 서버 찜 목록 다시 불러오기
  Future<void> _refresh() async {
    if (!_server) return;
    setState(() => _loading = true);
    await exploreStore.loadBookmarks();
    if (mounted) setState(() => _loading = false);
  }

  /// 화면에 보여줄 찜 목록
  /// 모집 중 → 마감 임박순, 마감된 활동은 맨 아래
  List<Program> _items() {
    final source = _server
        ? exploreStore.bookmarks
        : [...mockPrograms, ...exploreStore.all];
    final seen = <String>{};
    final list = [
      for (final p in source)
        if (exploreStore.isLiked(p.id) && seen.add(p.id)) p,
    ];
    list.sort((a, b) {
      if (a.closed != b.closed) return a.closed ? 1 : -1;
      return a.deadline.compareTo(b.deadline);
    });
    return list;
  }

  Future<void> _unlike(Program p) async {
    final messenger = ScaffoldMessenger.of(context);
    await exploreStore.toggleLike(p.id);
    if (!mounted) return;

    if (exploreStore.isLiked(p.id)) {
      // 서버 저장 실패로 되돌아감
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('찜 해제에 실패했어요.')));
      return;
    }

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('찜 목록에서 삭제했어요.'),
          action: SnackBarAction(
            label: '되돌리기',
            onPressed: () {
              if (!exploreStore.bookmarks.any((b) => b.id == p.id)) {
                exploreStore.bookmarks.insert(0, p);
              }
              exploreStore.toggleLike(p.id);
            },
          ),
        ),
      );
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
          '찜한 활동',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: exploreStore,
        builder: (context, _) {
          final items = _items();

          if (_loading && items.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _refresh,
            child: items.isEmpty
                ? const _EmptyView()
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: items.length + 1,
                    itemBuilder: (context, i) {
                      if (i == 0) return _countRow(items.length);
                      return _tile(items[i - 1]);
                    },
                  ),
          );
        },
      ),
    );
  }

  Widget _countRow(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Text(
        '총 $count개',
        style: const TextStyle(fontSize: 15, color: AppColors.textSecondary),
      ),
    );
  }

  Widget _tile(Program p) {
    return InkWell(
      onTap: () => openProgram(context, p),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Opacity(
              opacity: p.closed ? 0.4 : 1,
              child: PosterImage(p.poster, width: 96, height: 96),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [for (final t in p.tags) TagPill(t, small: true)],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    p.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      color: p.closed
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    p.host,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _status(p),
                ],
              ),
            ),
            IconButton(
              onPressed: () => _unlike(p),
              icon: const Icon(Icons.favorite_rounded, size: 26, color: _heart),
            ),
          ],
        ),
      ),
    );
  }

  /// 마감 / 마감일 미정 / 오늘 마감 / D-n (7일 이내는 빨간색)
  Widget _status(Program p) {
    final (String text, Color color) = p.closed
        ? ('마감', AppColors.placeholder)
        : !p.deadlineKnown
        ? ('마감일 미정', AppColors.textSecondary)
        : p.dDay == 0
        ? ('오늘 마감', _red)
        : ('D-${p.dDay}', p.dDay <= 7 ? _red : AppColors.primary);
    return Text(
      text,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    // 당겨서 새로고침이 되도록 ListView로 감쌈
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: const [
        SizedBox(height: 180),
        Icon(
          Icons.favorite_border_rounded,
          size: 48,
          color: AppColors.placeholder,
        ),
        SizedBox(height: 12),
        Text(
          '아직 찜한 활동이 없어요',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        SizedBox(height: 6),
        Text(
          '탐색에서 관심 있는 활동에 하트를 눌러 보세요',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: AppColors.placeholder),
        ),
      ],
    );
  }
}
