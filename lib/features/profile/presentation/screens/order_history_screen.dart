import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../shell/presentation/bloc/shell_bloc.dart';
import '../../../shell/presentation/bloc/shell_event.dart';
import '../../../shell/presentation/bloc/shell_state.dart';
import '../../../track/presentation/cubit/track_cubit.dart';
import '../../domain/entities/order_history_entity.dart';
import '../cubit/order_history_cubit.dart';
import '../cubit/order_history_state.dart';
import '../widgets/order_history_card.dart';

/// The customer's orders: the Orders tab in the shell, and also a pushed page
/// (from Profile and the drawer) with a back button.
class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key, this.isTab = false});

  final bool isTab;

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  @override
  void initState() {
    super.initState();
    if (!widget.isTab) {
      context.read<OrderHistoryCubit>().loadOrders();
    } else if (context.read<ShellBloc>().state.isAuthenticated) {
      _startTracking();
    }
  }

  /// Loads the orders and starts live updates for the active one. The tab is
  /// built with the shell, so this runs at launch and after login.
  void _startTracking() =>
      getIt<TrackCubit>().loadActiveOrder(keepCurrent: true);

  void _onShellChanged(BuildContext context, ShellState state) {
    if (!state.isAuthenticated) return;
    if (!_wasAuthenticated) {
      _startTracking();
    } else if (state.activeTabIndex == ShellTab.orders) {
      context.read<OrderHistoryCubit>().loadOrders();
    }
  }

  bool _wasAuthenticated = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.isTab) return _buildOrders();

    return BlocConsumer<ShellBloc, ShellState>(
      listenWhen: (prev, curr) {
        _wasAuthenticated = prev.isAuthenticated;
        return prev.isAuthenticated != curr.isAuthenticated ||
            prev.activeTabIndex != curr.activeTabIndex;
      },
      listener: _onShellChanged,
      buildWhen: (prev, curr) => prev.isAuthenticated != curr.isAuthenticated,
      builder: (context, state) =>
          state.isAuthenticated ? _buildOrders() : const _GuestState(),
    );
  }

  Widget _buildOrders() {
    return DefaultTabController(
      length: OrderTab.values.length,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(isTab: widget.isTab),
              const _OrderTabBar(),
              Expanded(
                child: BlocBuilder<OrderHistoryCubit, OrderHistoryState>(
                  builder: (context, state) {
                    if (state.isLoading && state.orders.isEmpty) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      );
                    }
                    return TabBarView(
                      children: [
                        for (final tab in OrderTab.values)
                          _OrderList(
                            tab: tab,
                            orders: state.orders
                                .where((order) => order.tab == tab)
                                .toList(),
                            error: state.orders.isEmpty ? state.error : null,
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.isTab});

  final bool isTab;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isTab) ...[
            GestureDetector(
              onTap: () => context.pop(),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 20,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
          ],
          const Text(
            AppStrings.tabOrders,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            AppStrings.ordersSubtitle,
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _OrderTabBar extends StatelessWidget {
  const _OrderTabBar();

  @override
  Widget build(BuildContext context) {
    const labelStyle = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
    return const TabBar(
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      padding: EdgeInsets.symmetric(horizontal: 4),
      labelPadding: EdgeInsets.symmetric(horizontal: 14),
      dividerColor: Colors.transparent,
      indicatorColor: AppColors.navy,
      labelColor: AppColors.textPrimary,
      unselectedLabelColor: AppColors.textSecondary,
      labelStyle: labelStyle,
      unselectedLabelStyle: labelStyle,
      // Same order as [OrderTab].
      tabs: [
        Tab(text: AppStrings.ordersActive),
        Tab(text: AppStrings.ordersCompleted),
        Tab(text: AppStrings.ordersCancelled),
      ],
    );
  }
}

class _OrderList extends StatelessWidget {
  const _OrderList({required this.tab, required this.orders, this.error});

  final OrderTab tab;
  final List<OrderHistoryEntity> orders;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => context.read<OrderHistoryCubit>().loadOrders(),
      child: orders.isEmpty
          ? _EmptyState(
              title:
                  error ??
                  switch (tab) {
                    OrderTab.active => AppStrings.noActiveOrdersYet,
                    OrderTab.completed => AppStrings.noCompletedOrders,
                    OrderTab.cancelled => AppStrings.noCancelledOrders,
                  },
              subtitle: error == null && tab == OrderTab.active
                  ? AppStrings.startOrdering
                  : null,
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 16),
              itemBuilder: (context, index) => OrderHistoryCard(
                key: ValueKey(orders[index].id),
                order: orders[index],
              ),
            ),
    );
  }
}

/// Orders need an account — never call the orders endpoint for guests.
class _GuestState extends StatelessWidget {
  const _GuestState();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: _Header(isTab: true),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('🧾', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 16),
                      const Text(
                        AppStrings.signInToSeeOrders,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        AppStrings.signInToSeeOrdersSubtitle,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      AppButton(
                        label: AppStrings.signIn,
                        backgroundColor: AppColors.navy,
                        onPressed: () => context.read<ShellBloc>().add(
                          const ShellTabChanged(ShellTab.profile),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.5,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🛍️', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
