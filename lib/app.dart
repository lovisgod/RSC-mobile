import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'core/services/notification_service.dart';
import 'core/services/socket_service.dart';
import 'core/storage/local_storage.dart';
import 'core/theme/app_theme.dart';
import 'main.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'features/auth/presentation/bloc/auth_state.dart';
import 'features/cart/presentation/cubit/cart_cubit.dart';
import 'features/favorites/presentation/cubit/favorites_cubit.dart';
import 'features/notifications/presentation/cubit/notifications_cubit.dart';
import 'features/profile/presentation/cubit/order_history_cubit.dart';
import 'features/profile/presentation/cubit/profile_cubit.dart';
import 'features/profile/presentation/cubit/rating_prompt_cubit.dart';
import 'features/shell/presentation/bloc/shell_bloc.dart';
import 'features/track/presentation/cubit/track_cubit.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Cold start counts as a foreground too — a delivery may have completed
    // while the app was killed.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => getIt<RatingPromptCubit>().refresh(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        getIt<RatingPromptCubit>().refresh();
        getIt<NotificationService>().refreshTrackedOrderIfPendingNotification();
        _reconnectSocketIfNeeded();
      case AppLifecycleState.paused:
        // No action — socket.io handles the background disconnect gracefully.
        debugPrint('[RSC App] App paused');
      case AppLifecycleState.detached:
        debugPrint('[RSC App] App detached');
      default:
        break;
    }
  }

  /// iOS suspends sockets in the background, and neither the connectivity
  /// listener nor the backoff timer fires while suspended — resume is the
  /// reliable moment to bring the connection back for a logged-in user.
  Future<void> _reconnectSocketIfNeeded() async {
    debugPrint('[RSC App] Resumed — checking socket connection');
    final userId = await getIt<LocalStorage>().getUserId();
    if (userId == null) return;

    final socketService = getIt<SocketService>();
    if (!socketService.isConnected) {
      debugPrint('[RSC App] Socket disconnected on resume — reconnecting');
      socketService.connect();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (_) => getIt<AuthBloc>()..add(const AuthCheckRequested()),
        ),
        BlocProvider<ShellBloc>(create: (_) => getIt<ShellBloc>()),
        BlocProvider<CartCubit>(create: (_) => getIt<CartCubit>()),
        BlocProvider<ProfileCubit>(
          create: (_) => getIt<ProfileCubit>()..loadProfile(),
        ),
        BlocProvider<OrderHistoryCubit>(
          create: (_) => getIt<OrderHistoryCubit>(),
        ),
        BlocProvider<FavoritesCubit>(
          create: (_) => getIt<FavoritesCubit>()..loadFavorites(),
        ),
        BlocProvider<NotificationsCubit>(
          create: (_) => getIt<NotificationsCubit>(),
        ),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listenWhen: (_, state) =>
            state is LogoutSuccess || state is LoginSuccess,
        listener: (context, state) {
          if (state is LogoutSuccess) {
            context.read<CartCubit>().clearCart();
            getIt<SocketService>().disconnect();
            getIt<RatingPromptCubit>().reset();
            getIt<TrackCubit>().cancelTracking();
            debugPrint('[RSC Socket] Disconnecting after logout');
          }
          context.read<ProfileCubit>().loadProfile();
          if (state is LoginSuccess) {
            context.read<NotificationsCubit>().loadNotifications();
            getIt<NotificationService>().refreshAndSaveToken();
            getIt<SocketService>().connect();
            getIt<RatingPromptCubit>().refresh();
            debugPrint('[RSC Socket] Connecting after login');
          }
        },
        child: MaterialApp.router(
          title: 'DineOut NG',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: scaffoldMessengerKey,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          routerConfig: appRouter,
        ),
      ),
    );
  }
}
