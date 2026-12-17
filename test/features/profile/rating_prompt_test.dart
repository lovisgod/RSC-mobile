import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rsc_mobile/core/constants/app_strings.dart';
import 'package:rsc_mobile/core/storage/local_storage.dart';
import 'package:rsc_mobile/features/profile/domain/entities/line_item_entity.dart';
import 'package:rsc_mobile/features/profile/domain/entities/order_history_entity.dart';
import 'package:rsc_mobile/features/profile/domain/repositories/order_repository.dart';
import 'package:rsc_mobile/features/profile/domain/repositories/rating_repository.dart';
import 'package:rsc_mobile/features/profile/domain/usecases/get_order_by_id_usecase.dart';
import 'package:rsc_mobile/features/profile/domain/usecases/get_orders_usecase.dart';
import 'package:rsc_mobile/features/profile/domain/usecases/rate_menu_item_usecase.dart';
import 'package:rsc_mobile/features/profile/presentation/cubit/rating_cubit.dart';
import 'package:rsc_mobile/features/profile/presentation/cubit/rating_prompt_cubit.dart';
import 'package:rsc_mobile/features/profile/presentation/widgets/rate_order_bottom_sheet.dart';
import 'package:rsc_mobile/features/track/domain/entities/order_event_entity.dart';

const _item = LineItemEntity(
  id: 'l1',
  menuItemId: 'm1',
  outletId: 'o1',
  subOrderId: 's1',
  itemNameSnapshot: 'Creamy Chicken Alfredo',
  unitPrice: 1,
  quantity: 1,
  lineTotal: 1,
  modifiers: [],
);

OrderHistoryEntity _order(
  String id, {
  required Duration deliveredAgo,
  String status = 'DELIVERED',
}) {
  final deliveredAt = DateTime.now().subtract(deliveredAgo);
  return OrderHistoryEntity(
    id: id,
    paymentReference: '',
    deliveryCode: '',
    status: status,
    deliveryMode: 'DELIVERY',
    deliveryAddress: '',
    subtotal: 0,
    deliveryFee: 0,
    vat: 0,
    total: 0,
    createdAt: deliveredAt.subtract(const Duration(hours: 1)),
    subOrders: const [],
    lineItems: const [_item],
    events: [
      OrderEventEntity(
        id: 'e',
        masterOrderId: id,
        masterStatus: status,
        note: '',
        createdAt: deliveredAt,
      ),
    ],
  );
}

class _FakeOrders extends Fake implements OrderRepository {
  List<OrderHistoryEntity> orders = [];
  bool failDetail = false;

  @override
  Future<List<OrderHistoryEntity>> getOrders() async => orders;

  @override
  Future<OrderHistoryEntity> getOrderById(String id) async {
    if (failDetail) throw Exception('offline');
    return orders.firstWhere((o) => o.id == id);
  }
}

class _FakeRatings extends Fake implements RatingRepository {
  bool fail = false;
  int calls = 0;

  @override
  Future<void> rateMenuItem(
    String menuItemId,
    int rating, {
    String? comment,
  }) async {
    calls++;
    if (fail) throw Exception('offline');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeOrders orders;
  late LocalStorage storage;
  late RatingPromptCubit cubit;

  RatingPromptCubit build() => RatingPromptCubit(
    GetOrdersUseCase(orders),
    GetOrderByIdUseCase(orders),
    storage,
  );

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'user_id': 'u1'});
    storage = const LocalStorage(FlutterSecureStorage());
    orders = _FakeOrders();
    cubit = build();
  });

  tearDown(() => cubit.close());

  group('RatingPromptCubit', () {
    test('prompts for an order delivered while the app was closed', () async {
      orders.orders = [_order('a', deliveredAgo: const Duration(hours: 2))];
      await cubit.refresh();
      expect(cubit.state.order?.id, 'a');
      expect(cubit.state.shouldAutoOpen, isTrue);
    });

    test('ignores fresh, old, and undelivered orders', () async {
      orders.orders = [
        _order('fresh', deliveredAgo: const Duration(minutes: 5)),
        _order('old', deliveredAgo: const Duration(days: 8)),
        _order(
          'active',
          deliveredAgo: const Duration(hours: 1),
          status: 'READY',
        ),
      ];
      await cubit.refresh();
      expect(cubit.state.order, isNull);
    });

    test(
      'prompts on its own once the delay passes with the app open',
      () async {
        orders.orders = [
          _order(
            'a',
            deliveredAgo:
                RatingPromptCubit.promptDelay -
                const Duration(milliseconds: 300),
          ),
        ];
        await cubit.refresh();
        expect(cubit.state.order, isNull);
        await Future<void>.delayed(const Duration(milliseconds: 600));
        expect(cubit.state.order?.id, 'a');
      },
    );

    test('a network failure does not lose the prompt', () async {
      orders
        ..orders = [_order('a', deliveredAgo: const Duration(hours: 2))]
        ..failDetail = true;
      await cubit.refresh();
      expect(cubit.state.order, isNull);
      orders.failDetail = false;
      await cubit.refresh();
      expect(cubit.state.order?.id, 'a');
    });

    test('auto-opens once, and handled survives logout', () async {
      orders.orders = [_order('a', deliveredAgo: const Duration(hours: 2))];
      await cubit.refresh();
      await cubit.markAutoOpened('a');
      await cubit.refresh();
      expect(cubit.state.order?.id, 'a');
      expect(cubit.state.shouldAutoOpen, isFalse);

      await cubit.markHandled('a');
      expect(cubit.state.order, isNull);
      await storage.clearSession();
      expect(await storage.getUserId(), isNull);
      expect(
        (await storage.getRatingPromptStatuses())['a'],
        RatingPromptStatus.handled,
      );
    });

    test('does nothing for guests', () async {
      FlutterSecureStorage.setMockInitialValues({});
      orders.orders = [_order('a', deliveredAgo: const Duration(hours: 2))];
      await cubit.refresh();
      expect(cubit.state.order, isNull);
    });
  });

  test('the same meal can be rated again in a later order', () async {
    final ratings = _FakeRatings();
    final rating = RatingCubit(RateMenuItemUsecase(ratings));
    expect(await rating.submitRating('a', 'm1', 5), isTrue);
    expect(await rating.submitRating('a', 'm1', 5), isTrue);
    expect(ratings.calls, 1);
    expect(await rating.submitRating('b', 'm1', 3), isTrue);
    expect(ratings.calls, 2);
  });

  testWidgets('failed submit keeps the sheet open, retry thanks', (
    tester,
  ) async {
    final ratings = _FakeRatings()..fail = true;
    var rated = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => BlocProvider(
                create: (_) => RatingCubit(RateMenuItemUsecase(ratings)),
                child: RateOrderBottomSheet(
                  lineItems: const [_item],
                  orderId: 'a',
                  onRated: () => rated++,
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.star_outline_rounded).at(3));
    await tester.pump();

    await tester.tap(find.text(AppStrings.submitRatings));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.ratingFailed), findsOneWidget);
    expect(find.text(AppStrings.thanksForFeedback), findsNothing);
    expect(find.text(AppStrings.rateYourOrder), findsOneWidget);
    expect(rated, 0);

    ratings.fail = false;
    await tester.tap(find.text(AppStrings.submitRatings));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.thanksForFeedback), findsOneWidget);
    expect(find.text(AppStrings.rateYourOrder), findsNothing);
    expect(rated, 1);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
