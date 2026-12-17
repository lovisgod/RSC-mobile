import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/cart/presentation/cubit/cart_cubit.dart';
import '../../features/cart/presentation/cubit/cart_state.dart';
import '../constants/app_strings.dart';
import '../theme/app_colors.dart';

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.activeIndex,
    required this.isAuthenticated,
    required this.onTabSelected,
    this.userInitials,
  });

  final int activeIndex;
  final bool isAuthenticated;
  final String? userInitials;
  final ValueChanged<int> onTabSelected;

  static const double _barHeight = 64;
  static const double _cartButtonSize = 56;
  // How far above the bar's top edge the floating Cart button sits.
  static const double _cartRaise = 20;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.rscBottomNavBg,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          SafeArea(
            top: false,
            child: Container(
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.divider, width: 0.5),
                ),
              ),
              height: _barHeight,
              child: Row(
                children: [
                  _buildItem(0, Icons.home_outlined, AppStrings.tabHome),
                  _buildItem(
                    1,
                    Icons.receipt_long_outlined,
                    AppStrings.tabOrders,
                  ),
                  _buildCartSlot(),
                  _buildItem(
                    3,
                    Icons.favorite_border_rounded,
                    AppStrings.tabMyItems,
                  ),
                  _buildProfileItem(),
                ],
              ),
            ),
          ),
          Positioned(
            top: -_cartRaise,
            child: _buildCartButton(context),
          ),
        ],
      ),
    );
  }

  Widget _buildItem(int index, IconData icon, String label) {
    final bool isActive = activeIndex == index;
    final Color color = isActive ? AppColors.navActive : AppColors.navInactive;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTabSelected(index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 26, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartSlot() {
    return Expanded(
      child: GestureDetector(
        onTap: () => onTabSelected(2),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // Reserves the space the floating Cart button visually occupies
            // so the label below lines up with the other tabs' labels.
            const SizedBox(height: _cartButtonSize - _cartRaise),
            const SizedBox(height: 4),
            const Text(
              AppStrings.tabCart,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartButton(BuildContext context) {
    return GestureDetector(
      onTap: () => onTabSelected(2),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: _cartButtonSize,
        height: _cartButtonSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.navActive,
          boxShadow: [
            BoxShadow(
              color: AppColors.navActive.withValues(alpha: 0.45),
              blurRadius: 16,
              spreadRadius: 1,
            ),
          ],
        ),
        child: BlocBuilder<CartCubit, CartState>(
          builder: (context, cartState) {
            final count = cartState.cart.totalItemCount;
            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.shopping_bag_outlined,
                  color: Colors.white,
                  size: 26,
                ),
                if (count > 0)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          count > 9 ? '9+' : '$count',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildProfileItem() {
    final bool isActive = activeIndex == 4;
    final bool showAvatar = isAuthenticated && userInitials != null;
    final Color color = isActive ? AppColors.navActive : AppColors.navInactive;

    final Widget iconWidget = showAvatar
        ? Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              userInitials!,
              style: const TextStyle(
                color: AppColors.textOnDark,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        : Icon(Icons.person_outline_rounded, size: 26, color: color);

    return Expanded(
      child: GestureDetector(
        onTap: () => onTabSelected(4),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            iconWidget,
            const SizedBox(height: 4),
            Text(
              AppStrings.tabProfile,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
