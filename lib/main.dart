import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/di/injection.dart';
import 'core/services/notification_service.dart';
import 'core/services/socket_service.dart';
import 'core/storage/local_storage.dart';
import 'firebase_options.dart';
import 'features/cart/data/datasources/cart_local_datasource.dart';
import 'features/cart/data/models/hive/cart_item_hive_model.dart';
import 'features/cart/data/models/hive/selected_modifier_hive_model.dart';

/// Lets non-widget code (SessionInterceptor) navigate and show a snackbar
/// without a BuildContext. Wired into GoRouter and MaterialApp.router below.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // debugPrint still writes to the device log in release builds, and these
  // messages include push tokens, addresses and payment links.
  if (kReleaseMode) debugPrint = (String? message, {int? wrapWidth}) {};

  final AppConfig appConfig = AppConfig.fromEnvironment();
  debugPrint('[RSC] Environment: ${appConfig.environment}');
  debugPrint('[RSC] Base URL: ${appConfig.baseUrl}');

  await dotenv.load(fileName: '.env.${appConfig.environment}');

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('[RSC] Firebase initialized');
  } catch (e) {
    debugPrint('[RSC] Firebase init failed: $e');
  }

  await Hive.initFlutter();
  Hive.registerAdapter(CartItemHiveModelAdapter());
  Hive.registerAdapter(SelectedModifierHiveModelAdapter());
  await Hive.openBox<CartItemHiveModel>(cartBoxName);

  await configureDependencies(appConfig);

  try {
    await getIt<NotificationService>().initialize();
  } catch (e) {
    debugPrint('[RSC] Notification service init failed: $e');
  }

  // Resume the realtime socket for an already-logged-in user on cold start.
  final storedUser = await getIt<LocalStorage>().getUser();
  if (storedUser != null) {
    getIt<SocketService>().connect();
    debugPrint('[RSC Socket] Connecting on app start (session found)');
  } else {
    debugPrint('[RSC] Skipping socket connect — guest user');
  }

  runApp(const App());
}
