import '../../domain/entities/order_history_entity.dart';

class RatingPromptState {
  /// Delivered order waiting to be rated; null hides the home card.
  final OrderHistoryEntity? order;

  /// True until the rating sheet has been opened automatically for [order].
  /// Afterwards only the home card keeps asking.
  final bool shouldAutoOpen;

  const RatingPromptState({this.order, this.shouldAutoOpen = false});
}
