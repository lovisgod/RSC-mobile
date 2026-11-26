import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/rsc_image.dart';
import '../../../menu/domain/entities/outlet.dart';

const ColorFilter _greyscaleFilter = ColorFilter.matrix([
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0, //
]);

class OutletCard extends StatelessWidget {
  const OutletCard({
    super.key,
    required this.outlet,
    required this.emoji,
    required this.cardColor,
    required this.onTap,
  });

  final Outlet outlet;
  final String emoji;
  final Color cardColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isOnline = outlet.isOnline;

    return IgnorePointer(
      ignoring: !isOnline,
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: isOnline ? 1.0 : 0.5,
          child: Container(
            height: 220,
            decoration: BoxDecoration(
              color: AppColors.rscPanel,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.hardEdge,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // ── Layer 1: full-bleed image ────────────────────────────
                Positioned.fill(
                  child: isOnline
                      ? _ImageArea(
                          outlet: outlet,
                          emoji: emoji,
                          cardColor: cardColor,
                        )
                      : ColorFiltered(
                          colorFilter: _greyscaleFilter,
                          child: _ImageArea(
                            outlet: outlet,
                            emoji: emoji,
                            cardColor: cardColor,
                          ),
                        ),
                ),

                // ── Layer 2: bottom-to-top dark scrim ────────────────────
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.3),
                          Colors.black.withValues(alpha: 0.75),
                        ],
                        stops: const [0.0, 0.4, 1.0],
                      ),
                    ),
                  ),
                ),

                // ── Layer 3: open/closed status badge ────────────────────
                Positioned(
                  top: 10,
                  left: 10,
                  child: _StatusBadge(isOnline: isOnline),
                ),

                // ── Layer 4: rating badge ─────────────────────────────────
                Positioned(
                  top: 10,
                  right: 10,
                  child: _RatingBadge(outlet: outlet),
                ),

                // ── Layer 5: order-now bar ────────────────────────────────
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: _OrderNowBar(isOnline: isOnline),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Image area ────────────────────────────────────────────────────────────────

class _ImageArea extends StatelessWidget {
  const _ImageArea({
    required this.outlet,
    required this.emoji,
    required this.cardColor,
  });

  final Outlet outlet;
  final String emoji;
  final Color cardColor;

  @override
  Widget build(BuildContext context) {
    return RscImage(
      imageUrl: outlet.imageUrl,
      width: double.infinity,
      height: double.infinity,
      fallback: Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: cardColor)),
          Center(child: Text(emoji, style: const TextStyle(fontSize: 56))),
        ],
      ),
    );
  }
}

// ── Open/closed status badge ────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.isOnline});

  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOnline ? AppColors.success : AppColors.neutralGray,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isOnline ? AppStrings.open : AppStrings.closed,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Rating badge ─────────────────────────────────────────────────────────────

class _RatingBadge extends StatelessWidget {
  const _RatingBadge({required this.outlet});

  final Outlet outlet;

  /// No outlet has live ratings yet (backend returns "0.00"/0 for all of
  /// them) — shown in place of a real average until ratingAverage updates to
  /// a non-zero value, matching the static placeholder the web app shows.
  static const _placeholderRating = '5.0';

  @override
  Widget build(BuildContext context) {
    final hasRating = outlet.ratingAverage > 0;
    final label = hasRating
        ? outlet.ratingAverage.toStringAsFixed(1)
        : _placeholderRating;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 13, color: AppColors.starRating),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Order-now bar ─────────────────────────────────────────────────────────────

class _OrderNowBar extends StatelessWidget {
  const _OrderNowBar({required this.isOnline});

  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 14, right: 6, top: 5, bottom: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              isOnline
                  ? AppStrings.orderNow.toUpperCase()
                  : AppStrings.unavailable.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOnline ? AppColors.navy : AppColors.neutralGray,
            ),
            child: Icon(
              isOnline ? Icons.arrow_forward_rounded : Icons.block,
              color: Colors.white,
              size: 16,
            ),
          ),
        ],
      ),
    );
  }
}
