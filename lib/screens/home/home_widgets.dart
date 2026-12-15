import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'home_data.dart';
import '../../core/activity_store.dart';

/// 이미지가 없으면 Material 아이콘으로 대신 표시
class AssetOrIcon extends StatelessWidget {
  const AssetOrIcon(
    this.path,
    this.icon, {
    super.key,
    this.size = 24,
    this.color,
  });
  final String path;
  final IconData icon;
  final double size;
  final Color? color; // 색을 입히고 싶을 때만 (하단 탭 등)

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      path,
      width: size,
      height: size,
      fit: BoxFit.contain,
      color: color,
      colorBlendMode: color == null ? null : BlendMode.srcIn,
      errorBuilder: (context, error, stack) =>
          Icon(icon, size: size * 0.9, color: color ?? AppColors.primary),
    );
  }
}

/// 포스터 (없으면 회색 박스)
class Poster extends StatelessWidget {
  const Poster(this.path, {super.key, this.radius = 12});
  final String path;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        path,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stack) => Container(
          color: AppColors.fieldBg,
          alignment: Alignment.center,
          child: const Icon(
            Icons.image_outlined,
            color: AppColors.placeholder,
            size: 32,
          ),
        ),
      ),
    );
  }
}

/// 섹션 제목 + 더보기
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.onMore, this.caption});
  final String title;
  final String? caption;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (caption != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      caption!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          if (onMore != null)
            GestureDetector(
              onTap: onMore,
              child: const Text(
                '더보기',
                style: TextStyle(fontSize: 14, color: AppColors.placeholder),
              ),
            ),
        ],
      ),
    );
  }
}

/// 인기 / 신규 / 대회 / 공모전 태그
class TagChip extends StatelessWidget {
  const TagChip(this.label, {super.key});
  final String label;

  static const _colors = {
    '인기': (Color(0xFFFFEDEF), Color(0xFFF04452)),
    '신규': (Color(0xFFE8F3FF), Color(0xFF0A8CFF)),
    '대회': (Color(0xFFF1EAFF), Color(0xFF8B5CF6)),
    '공모전': (Color(0xFFE6F8EF), Color(0xFF1FB57A)),
    '해커톤': (Color(0xFFFFF4E0), Color(0xFFF59E0B)),
  };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) =
        _colors[label] ?? (AppColors.fieldBg, AppColors.textSecondary);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

/// 인기/신규 활동 카드 (가로 스크롤)
class ContestCard extends StatefulWidget {
  const ContestCard(this.contest, {super.key});
  final Contest contest;

  @override
  State<ContestCard> createState() => _ContestCardState();
}

class _ContestCardState extends State<ContestCard> {
  bool _bookmarked = false; // TODO: BOOKMARK-01 연동

  @override
  Widget build(BuildContext context) {
    final c = widget.contest;
    return SizedBox(
      width: 170,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 125,
            child: Stack(
              children: [
                Poster(c.posterAsset),
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => setState(() => _bookmarked = !_bookmarked),
                    child: AssetOrIcon(
                      _bookmarked
                          ? '$homeDir/icon_heart_filled.png'
                          : '$homeDir/icon_heart.png',
                      _bookmarked ? Icons.favorite : Icons.favorite_border,
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 4, children: [for (final t in c.tags) TagChip(t)]),
          const SizedBox(height: 6),
          Text(
            c.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            c.org,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.play_arrow_rounded,
                size: 16,
                color: AppColors.placeholder,
              ),
              const SizedBox(width: 2),
              Text(
                '${c.views}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 최근 활동 카드
class RecentActivityCard extends StatelessWidget {
  const RecentActivityCard(this.item, {super.key});
  final Activity item;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AssetOrIcon(
                item.category.iconAsset,
                item.category.fallbackIcon,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                item.category.label,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Text(
                homePeriodText(item),
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              if (item.inProgress)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '진행 중',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// AI 맞춤 추천 큰 카드
class RecommendCard extends StatelessWidget {
  const RecommendCard(this.contest, {super.key});
  final Contest contest;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Poster(contest.posterAsset, radius: 15)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        contest.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (contest.dDay != null)
                      Text(
                        'D-${contest.dDay}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.error,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  contest.field,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
