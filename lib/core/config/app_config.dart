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

  /// Socket.io host. The website domain in [baseUrl] only proxies REST calls;
  /// realtime is served by the API domain directly.
  final String realtimeUrl;

  /// Where Moment sends the customer after paying. Must be an https URL:
  /// Moment's live page refuses to open custom schemes such as `rsc://`, which
  /// leaves the customer stranded on its page after a successful payment. The
  /// payment WebView intercepts it, so the page itself is never loaded.
  final String paymentRedirectBase;
  final String appName;

  const AppConfig._({
    required this.environment,
    required this.baseUrl,
    required this.realtimeUrl,
    required this.paymentRedirectBase,
    required this.appName,
  });

  static const AppConfig development = AppConfig._(
    environment: 'development',
    baseUrl: 'https://dev.dineout.com.ng',
    realtimeUrl: 'https://api-dev.dineout.com.ng',
    paymentRedirectBase: 'https://dev.dineout.com.ng/tracking',
    appName: 'DineOut NG Dev',
  );

  static const AppConfig staging = AppConfig._(
    environment: 'staging',
    baseUrl: 'https://staging.dineout.com.ng',
    realtimeUrl: 'https://api-staging.dineout.com.ng',
    paymentRedirectBase: 'https://staging.dineout.com.ng/tracking',
    appName: 'DineOut NG Staging',
  );

  static const AppConfig production = AppConfig._(
    environment: 'production',
    baseUrl: 'https://dineout.ng',
    realtimeUrl: 'https://api.dineout.ng',
    paymentRedirectBase: 'https://dineout.ng/tracking',
    appName: 'DineOut NG',
  );

  bool get isDevelopment => environment == 'development';
  bool get isStaging => environment == 'staging';
  bool get isProduction => environment == 'production';

  /// Whether [url] is Moment handing the customer back to the app.
  bool isPaymentReturnUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    final expected = Uri.parse(paymentRedirectBase);
    return uri.scheme == expected.scheme &&
        uri.host == expected.host &&
        (uri.path == expected.path || uri.path == '${expected.path}/');
  }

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
