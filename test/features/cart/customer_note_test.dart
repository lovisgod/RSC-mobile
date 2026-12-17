import 'package:flutter_test/flutter_test.dart';
import 'package:rsc_mobile/features/cart/domain/entities/cart_item_entity.dart';
import 'package:rsc_mobile/features/checkout/data/models/initiate_payment_item_model.dart';

CartItemEntity _item({String? note}) => CartItemEntity(
  id: 'line-1',
  menuItemId: 'item-1',
  outletId: 'outlet-1',
  outletName: 'Cactus',
  outletEmoji: '🍽️',
  itemNameSnapshot: 'Suya',
  itemImageUrl: '',
  unitPrice: 1000,
  basePrice: 1000,
  quantity: 1,
  selectedModifiers: const [],
  customerNote: note,
);

void main() {
  group('CartItemEntity.normalizeNote', () {
    test('trims surrounding whitespace', () {
      expect(CartItemEntity.normalizeNote('  no onions  '), 'no onions');
    });

    test('maps null, empty and blank to null', () {
      expect(CartItemEntity.normalizeNote(null), isNull);
      expect(CartItemEntity.normalizeNote(''), isNull);
      expect(CartItemEntity.normalizeNote('   '), isNull);
    });
  });

  group('CartItemEntity.copyWith', () {
    test('keeps the note when not specified', () {
      expect(
        _item(note: 'extra spicy').copyWith(quantity: 2).customerNote,
        'extra spicy',
      );
    });

    test('replaces the note', () {
      expect(
        _item(note: 'extra spicy').copyWith(customerNote: 'mild').customerNote,
        'mild',
      );
    });

    test('clears the note', () {
      expect(
        _item(
          note: 'extra spicy',
        ).copyWith(clearCustomerNote: true).customerNote,
        isNull,
      );
    });
  });

  group('InitiatePaymentItemModel.toJson', () {
    test('includes customerNote when set', () {
      const model = InitiatePaymentItemModel(
        menuItemId: 'item-1',
        quantity: 2,
        modifiers: [],
        customerNote: 'no onions',
      );
      expect(model.toJson(), {
        'menuItemId': 'item-1',
        'quantity': 2,
        'modifiers': <Map<String, dynamic>>[],
        'customerNote': 'no onions',
      });
    });

    test('omits customerNote when null', () {
      const model = InitiatePaymentItemModel(
        menuItemId: 'item-1',
        quantity: 1,
        modifiers: [],
      );
      expect(model.toJson().containsKey('customerNote'), isFalse);
    });
  });
}
