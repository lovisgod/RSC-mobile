import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../profile/presentation/cubit/rating_prompt_cubit.dart';
import '../../../profile/presentation/cubit/rating_prompt_state.dart';
import '../../../profile/presentation/widgets/rate_order_bottom_sheet.dart';

/// "How were your meals?" card for the latest delivered, unrated order.
/// Takes no space when there is nothing to rate.
class RateLastOrderCard extends StatelessWidget {
  const RateLastOrderCard({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = getIt<RatingPromptCubit>();
    return BlocBuilder<RatingPromptCubit, RatingPromptState>(
      bloc: cubit,
      builder: (context, state) {
        final order = state.order;
        if (order == null) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.rscFieldSurfaceDark,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                AppStrings.yourLastOrder,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                AppStrings.howWereYourMeals,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                order.lineItems
                    .map((item) => item.itemNameSnapshot)
                    .toSet()
                    .join(', '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  TextButton(
                    onPressed: () => cubit.markHandled(order.id),
                    child: const Text(
                      AppStrings.notNow,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => showRateOrderSheet(context, order),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      foregroundColor: AppColors.textOnDark,
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(AppStrings.rateMeals),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
