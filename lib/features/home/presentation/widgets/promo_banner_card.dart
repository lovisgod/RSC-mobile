import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/promo_offer.dart';

/// Renders the shared `card-discount.png` template — the burger photo,
/// "UP TO 30% OFF" badge, and "LIMITED TIME ONLY!" ribbon are baked into
/// that image — with just the promo's headline/body text overlaid on its
/// blank left side, matching the web layout instead of redrawing the badge
/// from promo fields.
class PromoBannerCard extends StatelessWidget {
  const PromoBannerCard({super.key, required this.promo});

  final PromoOffer promo;

  /// Template image is 1193×295 — the card is sized to this ratio so the
  /// whole template shows without cropping or distortion.
  static const templateAspectRatio = 1193 / 295;

  void _onTap(BuildContext context) {
    // These cards are currently static placeholders (no real promo backing
    // them yet), so there's nothing for a detail screen to show — send the
    // tap to Notifications instead until real, individually-linkable
    // campaigns exist.
    context.push(RouteNames.notifications);
  }

  @override
  Widget build(BuildContext context) {
    final words = promo.title.trim().split(RegExp(r'\s+'));
    final hasSecondLine = words.length > 1 && words.first.isNotEmpty;
    final firstLine =
        (hasSecondLine ? words.sublist(0, words.length - 1) : words)
            .join(' ')
            .toUpperCase();
    final secondLine = hasSecondLine ? words.last.toUpperCase() : '';

    return GestureDetector(
      onTap: () => _onTap(context),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(22)),
        child: AspectRatio(
          aspectRatio: templateAspectRatio,
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(AppAssets.cardDiscount, fit: BoxFit.fill),
              ),

              // Headline / subtitle, confined to the template's blank left
              // half so it never overlaps the baked-in burger/badge art.
              Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: 0.52,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          firstLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            height: 1.05,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                        if (hasSecondLine)
                          Text(
                            secondLine,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.success,
                              fontSize: 17,
                              height: 1.05,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                            ),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          promo.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 9.5,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
