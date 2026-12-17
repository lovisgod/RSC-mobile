import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rsc_mobile/core/services/socket_service.dart';
import 'package:rsc_mobile/core/storage/local_storage.dart';
import 'package:rsc_mobile/features/home/domain/repositories/home_repository.dart';
import 'package:rsc_mobile/features/menu/domain/entities/outlet.dart';
import 'package:rsc_mobile/features/profile/domain/entities/order_history_entity.dart';
import 'package:rsc_mobile/features/profile/domain/repositories/order_repository.dart';
import 'package:rsc_mobile/features/profile/domain/usecases/get_order_by_id_usecase.dart';
import 'package:rsc_mobile/features/profile/presentation/cubit/order_history_cubit.dart';
import 'package:rsc_mobile/features/profile/presentation/cubit/rating_prompt_cubit.dart';
import 'package:rsc_mobile/features/track/domain/usecases/stream_rider_location_usecase.dart';
import 'package:rsc_mobile/features/track/presentation/cubit/track_cubit.dart';

class _Storage implements LocalStorage {
  @override
  Future<String?> getUserId() async => 'user-1';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Socket implements SocketService {
  @override
  final ValueNotifier<bool> isConnectedNotifier = ValueNotifier(true);
  @override
  bool get isConnected => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Home implements HomeRepository {
  @override
  Future<List<Outlet>> getOutlets() async => const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _History implements OrderHistoryCubit {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Rating implements RatingPromptCubit {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Orders implements OrderRepository {
  final pending = <String, Completer<OrderHistoryEntity>>{};

  @override
  Future<OrderHistoryEntity> getOrderById(String id) =>
      (pending[id] = Completer()).future;

  void reply(String id, String status) => pending[id]!.complete(
    OrderHistoryEntity(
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
      createdAt: DateTime(2026),
      subOrders: const [],
      lineItems: const [],
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('a paid order replaces an older unpaid one being tracked', () async {
    final orders = _Orders();
    final cubit = TrackCubit(
      _History(),
      GetOrderByIdUseCase(orders),
      _Home(),
      _Socket(),
      StreamRiderLocationUsecase(orders),
      _Storage(),
      _Rating(),
    );

    final old = cubit.loadSpecificOrder('old');
    await pumpEventQueue();
    orders.reply('old', 'PENDING_PAYMENT');
    await old;
    expect(cubit.state.activeOrder?.id, 'old');

    final paid = cubit.loadSpecificOrder('paid');
    await pumpEventQueue();
    // The unpaid order must not stay on screen while the paid one loads.
    expect(cubit.state.activeOrder, isNull);
    expect(cubit.state.isLoading, isTrue);

    orders.reply('paid', 'CONFIRMED');
    await paid;
    expect(cubit.state.activeOrder?.id, 'paid');
    expect(cubit.state.activeOrder?.status, 'CONFIRMED');
    await cubit.close();
  });
}
