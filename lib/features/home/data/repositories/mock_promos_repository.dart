import '../../domain/entities/promo_offer.dart';
import '../../domain/repositories/promos_repository.dart';

/// Static placeholder for the Exclusive Discounts carousel — the backend has
/// no live promo campaigns configured yet, so this ships 2 generic promo
/// cards (copy mirrors the web app's "Hungry For More?" banner) instead of
/// leaving the section empty. Swap back to [PromosRepositoryImpl] in
/// injection.dart once real campaigns exist.
class MockPromosRepository implements PromosRepository {
  @override
  Future<List<PromoOffer>> getActivePromos() async {
    return _promos;
  }

  static final List<PromoOffer> _promos = [
    PromoOffer(
      id: 'placeholder-promo-1',
      code: '',
      title: 'Hungry For More?',
      body: 'Enjoy amazing deals from your favorite outlets daily!',
      discountTarget: 'ORDER',
      discountPercent: 30,
      scope: 'ALL_OUTLETS',
      isActive: true,
    ),
    PromoOffer(
      id: 'placeholder-promo-2',
      code: '',
      title: 'Craving Something Extra?',
      body: 'Grab daily discounts from your favorite kitchens!',
      discountTarget: 'ORDER',
      discountPercent: 30,
      scope: 'ALL_OUTLETS',
      isActive: true,
    ),
  ];
}
