import '../entities/preparation_suggestion_entity.dart';

abstract interface class PreparationSuggestionsRepository {
  /// [menuItemId] narrows results to suggestions for that dish (the
  /// backend returns item-specific suggestions when it's provided).
  Future<List<PreparationSuggestionEntity>> getSuggestions(
    String outletId, {
    String? menuItemId,
    String? q,
  });
}
