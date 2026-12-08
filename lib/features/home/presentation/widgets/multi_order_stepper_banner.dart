import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';

/// Mirrors the web "Single or multiple orders, one payment, one delivery"
/// explainer verbatim: centered headline over a green gradient card, with
/// the 3 steps as a centered horizontal row of bordered pills — same copy,
/// colors, and position in the scroll (right after Exclusive Discounts).
class MultiOrderStepperBanner extends StatelessWidget {
  const MultiOrderStepperBanner({super.key});

  /// Gold accent used for the highlighted words/number badges — matches the
  /// web reference asset's yellow, which isn't one of the app's existing
  /// brand tokens.
  static const _accentGold = Color(0xFFF2C94C);
  static const _gradientStart = Color(0xFF0D3B20);
  static const _gradientEnd = Color(0xFF2E8B4F);

  static const _steps = [
    AppStrings.multiOrderBannerStep1,
    AppStrings.multiOrderBannerStep2,
    AppStrings.multiOrderBannerStep3,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gradientStart, _gradientEnd],
        ),
      ),
      child: Column(
        children: [
          RichText(
            textAlign: TextAlign.center,
            text: const TextSpan(
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                height: 1.25,
              ),
              children: [
                TextSpan(text: 'Single or multiple orders, '),
                TextSpan(
                  text: 'one payment, one delivery',
                  style: TextStyle(color: _accentGold),
                ),
                TextSpan(text: ' — in 3 steps.'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _steps.length; i++)
                _StepPill(number: i + 1, label: _steps[i]),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({required this.number, required this.label});

  final int number;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 5, 11, 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: MultiOrderStepperBanner._accentGold,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0D3B20),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
