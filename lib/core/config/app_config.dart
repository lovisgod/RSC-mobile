import 'package:flutter/services.dart' show appFlavor;

/// Environment configuration selected at build/run time via
/// `--dart-define=ENVIRONMENT=development|staging|production`, falling back
/// to the Android/iOS build flavor (`--flavor production` etc.).
///
/// All URLs in the app come from here — never hardcode a URL elsewhere.
/// Registered as a singleton in DI; access via `getIt<AppConfig>()`.
class AppConfig {
  final String environment;
  final String baseUrl;
  final String paymentRedirectBase;
  final String appName;

  const AppConfig._({
    required this.environment,
    required this.baseUrl,
    required this.paymentRedirectBase,
    required this.appName,
  });

  static const AppConfig development = AppConfig._(
    environment: 'development',
    baseUrl: 'https://dev.dineout.com.ng',
    paymentRedirectBase: 'https://dev.dineout.com.ng/tracking',
    appName: 'DineOut NG Dev',
  );

  static const AppConfig staging = AppConfig._(
    environment: 'staging',
    baseUrl: 'https://staging.dineout.com.ng',
    paymentRedirectBase: 'https://staging.dineout.com.ng/tracking',
    appName: 'DineOut NG Staging',
  );

  static const AppConfig production = AppConfig._(
    environment: 'production',
    baseUrl: 'https://dineout.ng',
    paymentRedirectBase: 'https://dineout.ng/tracking',
    appName: 'DineOut NG',
  );

  bool get isDevelopment => environment == 'development';
  bool get isStaging => environment == 'staging';
  bool get isProduction => environment == 'production';

  /// Resolution order: `--dart-define=ENVIRONMENT`, then the build flavor
  /// (so `flutter build appbundle --flavor production` targets production
  /// without an extra define), then development so a plain `flutter run`
  /// still works.
  static AppConfig fromEnvironment() {
    const define = String.fromEnvironment('ENVIRONMENT');
    final env = define.isNotEmpty ? define : (appFlavor ?? 'development');
    switch (env) {
      case 'staging':
        return AppConfig.staging;
      case 'production':
        return AppConfig.production;
      default:
        return AppConfig.development;
    }
  }

  @override
  String toString() => 'AppConfig($environment: $baseUrl)';
}
