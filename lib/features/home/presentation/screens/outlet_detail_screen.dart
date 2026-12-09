import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/category_availability.dart';
import '../../../../core/widgets/rsc_image.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../../menu/domain/entities/category.dart';
import '../../../menu/domain/entities/outlet.dart';
import '../bloc/outlet_detail_bloc.dart';
import '../bloc/outlet_detail_event.dart';
import '../bloc/outlet_detail_state.dart';
import '../widgets/menu_item_card.dart';

class OutletDetailScreen extends StatelessWidget {
  const OutletDetailScreen({super.key, required this.outlet});

  final Outlet outlet;

  // Per-outlet emoji (same mapping as home screen)
  static const _outletEmojis = <String, String>{
    'f47ac10b-58cc-4372-a567-0e02b2c3d479': '🔥',
    '550e8400-e29b-41d4-a716-446655440000': '🍜',
    '6ba7b810-9dad-11d1-80b4-00c04fd430c8': '🍲',
    '7c9e6679-7425-40de-944b-e07fc1f90ae7': '🍔',
  };

  String get _emoji => _outletEmojis[outlet.id] ?? '🍽️';

  // Prefer the purpose-built banner image for this full-bleed header over
  // the small card thumbnail, falling back to the thumbnail if an outlet
  // doesn't have a banner yet.
  String? get _headerImageUrl {
    final banner = outlet.bannerUrl;
    if (banner != null && banner.isNotEmpty) return banner;
    return outlet.imageUrl.isNotEmpty ? outlet.imageUrl : null;
  }

  // Matches the sheet's initialChildSize (0.60) plus a small overlap so the
  // banner extends slightly behind the sheet's rounded top edge instead of
  // leaving a gap of bare background while dragging.
  static const double _headerHeightFraction = 0.42;

  @override
  Widget build(BuildContext context) {
    final headerImageUrl = _headerImageUrl;
    final headerHeight =
        MediaQuery.sizeOf(context).height * _headerHeightFraction;
    return Scaffold(
      backgroundColor: AppColors.navyDark,
      body: Stack(
        children: [
          // ── Navy header: outlet photo when available, else emoji ────────
          if (headerImageUrl != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: headerHeight,
              child: RscImage(
                imageUrl: headerImageUrl,
                width: double.infinity,
                height: headerHeight,
                fallback: ColoredBox(
                  color: AppColors.navyDark,
                  child: Center(
                    child: Text(_emoji, style: const TextStyle(fontSize: 84)),
                  ),
                ),
              ),
            ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _CircleBackButton(onTap: () => context.pop()),
                  ),
                  if (headerImageUrl == null) ...[
                    const SizedBox(height: 20),
                    Text(_emoji, style: const TextStyle(fontSize: 84)),
                  ],
                ],
              ),
            ),
          ),

          // ── White sliding sheet ──────────────────────────────────────────
          DraggableScrollableSheet(
            initialChildSize: 0.60,
            minChildSize: 0.60,
            maxChildSize: 1.0,
            snap: true,
            snapSizes: const [0.60, 1.0],
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: BlocBuilder<OutletDetailBloc, OutletDetailState>(
                  builder: (context, state) {
                    if (state is OutletDetailLoading ||
                        state is OutletDetailInitial) {
                      return _ShimmerSheet(controller: scrollController);
                    }
                    if (state is OutletDetailError) {
                      return _ErrorSheet(message: state.message);
                    }
                    if (state is OutletDetailLoaded) {
                      return CustomScrollView(
                        controller: scrollController,
                        slivers: [
                          // Drag handle + outlet info
                          SliverToBoxAdapter(
                            child: _OutletInfoSection(outlet: outlet),
                          ),

                          // Offline banner — only reachable via search/deep
                          // link, since the home screen already blocks taps
                          // on offline outlet cards.
                          if (!outlet.isOnline)
                            const SliverToBoxAdapter(child: _OfflineBanner()),

                          // Category dropdown
                          SliverToBoxAdapter(
                            child: _MenuCategorySelector(
                              categories: state.categories,
                              selectedId: state.selectedCategoryId,
                              onChanged: (id) => context
                                  .read<OutletDetailBloc>()
                                  .add(OutletDetailCategorySelected(id)),
                            ),
                          ),

                          // Selected category heading
                          if (state.categories.isNotEmpty)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  0,
                                  20,
                                  12,
                                ),
                                child: Text(
                                  state.selectedCategoryName,
                                  style: AppTextStyles.h3,
                                ),
                              ),
                            ),

                          // Menu items
                          if (!state.isSelectedCategoryAvailable)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 32,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        AppStrings.categoryUnavailable,
                                        textAlign: TextAlign.center,
                                        style: AppTextStyles.body.copyWith(
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        CategoryAvailability
                                            .availabilityWindowMessage(
                                              state.selectedCategory,
                                            ),
                                        textAlign: TextAlign.center,
                                        style: AppTextStyles.caption,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          else if (state.selectedItems.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Text(
                                  AppStrings.noMenuItems,
                                  style: AppTextStyles.body.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            )
                          else
                            SliverList(
                              delegate: SliverChildBuilderDelegate((
                                context,
                                index,
                              ) {
                                final item = state.selectedItems[index];
                                return Column(
                                  children: [
                                    MenuItemCard(
                                      item: item,
                                      outletId: outlet.id,
                                      outletName: outlet.name,
                                      outletIsOnline: outlet.isOnline,
                                      onAddTap: () => context.push(
                                        RouteNames.itemDetailPath(
                                          outlet.id,
                                          item.id,
                                        ),
                                        extra: {
                                          'menuItem': item,
                                          'outlet': outlet,
                                        },
                                      ),
                                    ),
                                    if (index < state.selectedItems.length - 1)
                                      const Divider(
                                        height: 1,
                                        indent: 16,
                                        endIndent: 16,
                                        color: AppColors.divider,
                                      ),
                                  ],
                                );
                              }, childCount: state.selectedItems.length),
                            ),

                          const SliverToBoxAdapter(child: SizedBox(height: 32)),
                        ],
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── Back button ───────────────────────────────────────────────────────────────

class _CircleBackButton extends StatelessWidget {
  const _CircleBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.overlayButton,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.20),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 16,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

// ── Outlet info section ───────────────────────────────────────────────────────

class _OutletInfoSection extends StatelessWidget {
  const _OutletInfoSection({required this.outlet});

  final Outlet outlet;

  @override
  Widget build(BuildContext context) {
    // No outlet has live ratings yet (backend returns 0 for all of them) —
    // show the same placeholder the outlet card shows until ratingAverage
    // updates to a non-zero value, rather than a dimmed "New" label.
    final hasRating = outlet.ratingAverage > 0;
    final ratingLabel = hasRating
        ? outlet.ratingAverage.toStringAsFixed(1)
        : '5.0';
    const ratingColor = AppColors.starRating;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 4),

          // Name
          Text(
            outlet.name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),

          // Cuisine
          Text(
            outlet.cuisineType,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),

          // Info row
          Row(
            children: [
              Icon(Icons.star_rounded, size: 15, color: ratingColor),
              const SizedBox(width: 4),
              Text(
                ratingLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ratingColor,
                ),
              ),
              // Hidden entirely when no menu item on this outlet has a
              // delivery-time estimate.
              if (outlet.deliveryTimeRange != null) ...[
                const SizedBox(width: 16),
                const Icon(
                  Icons.access_time_rounded,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  outlet.deliveryTimeRange!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              // const SizedBox(width: 16),
              // const Text('🛵', style: TextStyle(fontSize: 13)),
              // const SizedBox(width: 4),
              // const Text(
              //   '₦500 delivery',
              //   style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              // ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Offline banner ────────────────────────────────────────────────────────────

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.neutralGray,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('⚠️', style: TextStyle(fontSize: 13)),
          SizedBox(width: 6),
          Text(
            AppStrings.kitchenUnavailable,
            style: TextStyle(
              color: AppColors.surface,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Category dropdown ───────────────────────────────────────────────────────

class _MenuCategorySelector extends StatelessWidget {
  const _MenuCategorySelector({
    required this.categories,
    required this.selectedId,
    required this.onChanged,
  });

  final List<MenuCategory> categories;
  final String selectedId;
  final ValueChanged<String> onChanged;

  String get _selectedName => categories
      .firstWhere((c) => c.id == selectedId, orElse: () => categories.first)
      .name;

  Future<void> _openPicker(BuildContext context) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.55,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppStrings.menuCategoryLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      color: AppColors.divider,
                      indent: 8,
                      endIndent: 8,
                    ),
                    itemBuilder: (_, index) {
                      final cat = categories[index];
                      final isSelected = cat.id == selectedId;
                      return ListTile(
                        onTap: () => Navigator.pop(sheetContext, cat.id),
                        title: Text(
                          cat.name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: isSelected
                                ? AppColors.navActive
                                : AppColors.textPrimary,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_rounded,
                                color: AppColors.navActive,
                              )
                            : null,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
    if (selected != null) onChanged(selected);
  }

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            AppStrings.menuCategoryLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openPicker(context),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _selectedName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.textPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Shimmer sheet ─────────────────────────────────────────────────────────────

class _ShimmerSheet extends StatelessWidget {
  const _ShimmerSheet({required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: controller,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 4),
          const ShimmerBox(
            height: 22,
            width: 160,
            radius: 8,
            margin: EdgeInsets.fromLTRB(20, 0, 20, 8),
          ),
          const ShimmerBox(
            height: 14,
            width: 220,
            radius: 6,
            margin: EdgeInsets.fromLTRB(20, 0, 20, 8),
          ),
          const ShimmerBox(
            height: 14,
            width: 260,
            radius: 6,
            margin: EdgeInsets.fromLTRB(20, 0, 20, 20),
          ),
          // Tab shimmer
          Row(
            children: [
              const ShimmerBox(
                height: 20,
                width: 70,
                radius: 10,
                margin: EdgeInsets.fromLTRB(16, 0, 8, 0),
              ),
              const ShimmerBox(
                height: 20,
                width: 60,
                radius: 10,
                margin: EdgeInsets.fromLTRB(0, 0, 8, 0),
              ),
              const ShimmerBox(height: 20, width: 50, radius: 10),
            ],
          ),
          const SizedBox(height: 16),
          // Item shimmers
          ...List.generate(
            4,
            (_) => const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  ShimmerBox(height: 80, width: 80, radius: 12),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(height: 14, radius: 6),
                        SizedBox(height: 8),
                        ShimmerBox(height: 12, radius: 5),
                        SizedBox(height: 6),
                        ShimmerBox(height: 14, width: 80, radius: 6),
                      ],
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
}

// ── Error sheet ───────────────────────────────────────────────────────────────

class _ErrorSheet extends StatelessWidget {
  const _ErrorSheet({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 32),
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: AppColors.textHint,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
