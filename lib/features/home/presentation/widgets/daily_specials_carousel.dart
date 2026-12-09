import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/rsc_image.dart';
import '../../../../core/di/injection.dart';
import '../../../cart/domain/entities/cart_item_entity.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../domain/entities/daily_special.dart';
import '../../domain/repositories/daily_specials_repository.dart';
import 'menu_item_card.dart' show MenuItemCard;

class DailySpecialsCarousel extends StatefulWidget {
  const DailySpecialsCarousel({super.key});

  @override
  State<DailySpecialsCarousel> createState() => _DailySpecialsCarouselState();
}

class _DailySpecialsCarouselState extends State<DailySpecialsCarousel> {
  final _repository = getIt<DailySpecialsRepository>();
  final _pageController = PageController(viewportFraction: 0.86);
  List<DailySpecial> _specials = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final specials = await _repository.getDailySpecials();
    if (!mounted) return;
    setState(() => _specials = specials);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  '🔥 ${AppStrings.dailySpecials}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (_specials.isNotEmpty)
                GestureDetector(
                  onTap: () => context.push(
                    RouteNames.dailySpecialsList,
                    extra: _specials,
                  ),
                  child: const Text(
                    AppStrings.viewAll,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_specials.isEmpty)
          const _DailySpecialsEmptyCard()
        else
          SizedBox(
            height: 150,
            child: PageView.builder(
              controller: _pageController,
              padEnds: false,
              itemCount: _specials.length,
              itemBuilder: (context, index) => Padding(
                padding: EdgeInsets.only(left: index == 0 ? 20 : 0, right: 12),
                child: DailySpecialCard(special: _specials[index]),
              ),
            ),
          ),
        if (_specials.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Center(
              child: SmoothPageIndicator(
                controller: _pageController,
                count: _specials.length,
                effect: WormEffect(
                  dotHeight: 6,
                  dotWidth: 6,
                  activeDotColor: AppColors.navy,
                  dotColor: AppColors.divider,
                ),
              ),
            ),
          ),
        const SizedBox(height: 20),
      ],
    );
  }
}

// ── Empty state ──────────────────────────────────────────────────────────────

class _DailySpecialsEmptyCard extends StatelessWidget {
  const _DailySpecialsEmptyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.rscFieldSurfaceDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.navActiveBackground,
              borderRadius: BorderRadius.circular(28),
            ),
            child: const Icon(
              Icons.local_fire_department_outlined,
              size: 30,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            AppStrings.noDailySpecialsAvailable,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.noDailySpecialsAvailableDescription,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Card ─────────────────────────────────────────────────────────────────────

class DailySpecialCard extends StatelessWidget {
  const DailySpecialCard({super.key, required this.special});

  final DailySpecial special;

  void _addToCart(BuildContext context) {
    context.read<CartCubit>().addItem(
      CartItemEntity(
        id: CartCubit.generateId(),
        menuItemId: special.menuItemRef.id,
        outletId: special.menuItemRef.outletId,
        outletName: special.outletName,
        outletEmoji: MenuItemCard.emojiForItemName(special.menuItemRef.name),
        itemNameSnapshot: special.menuItemRef.name,
        itemImageUrl: special.menuItemRef.imageUrl ?? '',
        unitPrice: special.discountedPrice,
        basePrice: special.originalPrice,
        quantity: 1,
        selectedModifiers: const [],
      ),
    );

    AppSnackbar.show(
      context,
      message: '${special.menuItemRef.name} ${AppStrings.itemAddedToCart}',
      emoji: '✓',
      type: AppSnackbarType.success,
    );
  }

  static const _circleSize = 104.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.rscFieldSurfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Info ─────────────────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: special.isTodaysPick
                          ? AppColors.primary
                          : AppColors.success,
                    ),
                  ),
                  child: Text(
                    special.isTodaysPick
                        ? AppStrings.todaysPick
                        : '${special.discountPercent}% OFF',
                    style: TextStyle(
                      color: special.isTodaysPick
                          ? AppColors.primary
                          : AppColors.success,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  special.menuItemRef.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  special.menuItemRef.description,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      formatNaira(special.discountedPrice),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      formatNaira(special.originalPrice),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textHint,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // ── Circular image + add button ────────────────────────────────
          SizedBox(
            width: _circleSize,
            height: _circleSize,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ClipOval(
                  child: RscImage(
                    imageUrl: special.menuItemRef.imageUrl,
                    width: _circleSize,
                    height: _circleSize,
                    fit: BoxFit.cover,
                    fallback: Container(
                      color: AppColors.imagePlaceholder,
                      alignment: Alignment.center,
                      child: Text(
                        MenuItemCard.emojiForItemName(
                          special.menuItemRef.name,
                        ),
                        style: const TextStyle(fontSize: 36),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: GestureDetector(
                    onTap: () => _addToCart(context),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.rscFieldSurfaceDark,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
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
