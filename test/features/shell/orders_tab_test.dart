import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rsc_mobile/core/constants/app_strings.dart';
import 'package:rsc_mobile/core/di/injection.dart';
import 'package:rsc_mobile/core/widgets/app_bottom_nav.dart';
import 'package:rsc_mobile/features/cart/domain/entities/cart_entity.dart';
import 'package:rsc_mobile/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:rsc_mobile/features/cart/presentation/cubit/cart_state.dart';
import 'package:rsc_mobile/features/profile/presentation/cubit/order_history_cubit.dart';
import 'package:rsc_mobile/features/profile/presentation/cubit/order_history_state.dart';
import 'package:rsc_mobile/features/profile/presentation/screens/order_history_screen.dart';
import 'package:rsc_mobile/features/shell/presentation/bloc/shell_bloc.dart';
import 'package:rsc_mobile/features/shell/presentation/bloc/shell_event.dart';
import 'package:rsc_mobile/features/shell/presentation/bloc/shell_state.dart';
import 'package:rsc_mobile/features/track/presentation/cubit/track_cubit.dart';

class _FakeCubit<S> extends Fake {
  _FakeCubit(this.state);
  S state;
  final _controller = StreamController<S>.broadcast();
  Stream<S> get stream => _controller.stream;
  bool get isClosed => false;
  Future<void> close() => _controller.close();
  void push(S next) {
    state = next;
    _controller.add(next);
  }
}

class _FakeShell extends _FakeCubit<ShellState> implements ShellBloc {
  _FakeShell() : super(ShellState.initial());
}

class _FakeCart extends _FakeCubit<CartState> implements CartCubit {
  _FakeCart() : super(CartState(cart: CartEntity.empty()));
}

class _FakeOrders extends _FakeCubit<OrderHistoryState>
    implements OrderHistoryCubit {
  _FakeOrders() : super(const OrderHistoryState());
  int loads = 0;

  @override
  Future<void> loadOrders() async => loads++;
}

class _FakeTrack extends Fake implements TrackCubit {
  int loads = 0;

  @override
  Future<void> loadActiveOrder({bool keepCurrent = false}) async {
    expect(keepCurrent, isTrue);
    loads++;
  }
}

void main() {
  testWidgets('bottom nav: Home, Orders, Cart, My Items, Profile', (
    tester,
  ) async {
    final tapped = <int>[];
    await tester.pumpWidget(
      BlocProvider<CartCubit>.value(
        value: _FakeCart(),
        child: MaterialApp(
          home: Scaffold(
            bottomNavigationBar: AppBottomNav(
              activeIndex: 0,
              isAuthenticated: false,
              onTabSelected: tapped.add,
            ),
          ),
        ),
      ),
    );
    const labels = [
      AppStrings.tabHome,
      AppStrings.tabOrders,
      AppStrings.tabCart,
      AppStrings.tabMyItems,
      AppStrings.tabProfile,
    ];
    final xs = [for (final l in labels) tester.getCenter(find.text(l)).dx];
    expect(xs, [...xs]..sort());

    await tester.tap(find.text(AppStrings.tabOrders));
    await tester.tap(find.text(AppStrings.tabMyItems));
    expect(tapped, [ShellTab.orders, ShellTab.myItems]);
  });

  testWidgets('orders tab: guests never load; login and reselect do', (
    tester,
  ) async {
    final shell = _FakeShell();
    final orders = _FakeOrders();
    final track = _FakeTrack();
    getIt.registerSingleton<TrackCubit>(track);
    addTearDown(getIt.reset);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ShellBloc>.value(value: shell),
          BlocProvider<OrderHistoryCubit>.value(value: orders),
        ],
        child: const MaterialApp(home: OrderHistoryScreen(isTab: true)),
      ),
    );
    expect(find.text(AppStrings.signInToSeeOrders), findsOneWidget);
    shell.push(shell.state.copyWith(activeTabIndex: ShellTab.orders));
    await tester.pump();
    expect(orders.loads + track.loads, 0);

    shell.push(shell.state.copyWith(isAuthenticated: true, activeTabIndex: 0));
    await tester.pump();
    await tester.pump();
    expect(track.loads, 1);
    expect(find.text(AppStrings.signInToSeeOrders), findsNothing);
    expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsNothing);

    shell.push(shell.state.copyWith(activeTabIndex: ShellTab.orders));
    await tester.pump();
    expect(orders.loads, 1);
    expect(track.loads, 1);
  });
}
