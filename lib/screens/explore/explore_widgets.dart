import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'explore_data.dart';
import 'program_detail_screen.dart';

void openProgram(BuildContext context, Program p) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => ProgramDetailScreen(program: p)));
}

class TagPill extends StatelessWidget {
  const TagPill(this.tag, {super.key, this.small = false});
  final String tag;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = exploreTagColors(tag);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 8 : 10,
        vertical: small ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        tag,
        style: TextStyle(
          fontSize: small ? 12 : 14,
          fontWeight: FontWeight.w500,
          color: fg,
        ),
      ),
    );
  }
}

/// 포스터
/// - http로 시작하면 서버 이미지(인터넷)에서 불러옴
/// - 아니면 assets 파일
/// - 경로가 비었거나, 불러오는 중이거나, 실패하면 회색 박스
class PosterImage extends StatelessWidget {
  const PosterImage(
    this.path, {
    super.key,
    this.width,
    required this.height,
    this.radius = 12,
  });

  final String path;
  final double? width;
  final double height;
  final double radius;

  Widget _placeholder() => Container(
    width: width ?? double.infinity,
    height: height,
    color: const Color(0xFFE9ECF1),
  );

  @override
  Widget build(BuildContext context) {
    final w = width ?? double.infinity;
    Widget image;

    if (path.isEmpty) {
      image = _placeholder();
    } else if (path.startsWith('http')) {
      image = Image.network(
        path,
        width: w,
        height: height,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : _placeholder(),
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    } else {
      image = Image.asset(
        path,
        width: w,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }

    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: image);
  }
}

/// 찜 하트
/// TODO: BOOKMARK-01 서버 연동 (지금은 앱 안에서만 저장)
class HeartButton extends StatelessWidget {
  const HeartButton(this.programId, {super.key, this.size = 30});
  final String programId;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: exploreStore,
      builder: (context, _) {
        final liked = exploreStore.isLiked(programId);
        return GestureDetector(
          onTap: () => exploreStore.toggleLike(programId),
          child: Icon(
            Icons.favorite_rounded,
            size: size,
            color: liked
                ? const Color(0xFFFF5A5A)
                : Colors.white.withValues(alpha: 0.85),
          ),
        );
      },
    );
  }
}

/// D-34 / 오늘 마감
class DdayBadge extends StatelessWidget {
  const DdayBadge(this.dDay, {super.key});
  final int dDay;

  @override
  Widget build(BuildContext context) {
    final today = dDay == 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: today
            ? const Color(0xFFFF4D4D)
            : Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        today ? '오늘 마감' : 'D-$dDay',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: today ? Colors.white : AppColors.textDark,
        ),
      ),
    );
  }
}

/// 섹션 제목 + 더보기
class ExploreSectionHeader extends StatelessWidget {
  const ExploreSectionHeader(this.title, {super.key, this.onMore});
  final String title;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          if (onMore != null)
            GestureDetector(
              onTap: onMore,
              child: const Text(
                '더보기',
                style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

/// 가로 목록용 카드 (추천, 인기)
class ProgramCard extends StatelessWidget {
  const ProgramCard(this.p, {super.key});
  final Program p;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openProgram(context, p),
      child: SizedBox(
        width: 290,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                PosterImage(p.poster, width: 290, height: 190),
                Positioned(top: 10, right: 10, child: HeartButton(p.id)),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 6, children: [for (final t in p.tags) TagPill(t)]),
            const SizedBox(height: 10),
            Text(
              p.title,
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
              p.host,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            // 서버에는 조회수가 없어서 0이면 숨김
            if (p.views > 0) ...[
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
                    '${p.views}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
