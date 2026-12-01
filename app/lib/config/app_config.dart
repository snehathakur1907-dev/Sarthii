/// How the app gets its data (FD45). Chosen at build time with
/// `--dart-define=SARTHI_MODE=prototype|development|production`.
enum AppMode {
  /// Mock services only; all data stays on the phone for this session. The
  /// external testing APKs use this mode with the `.invalid` placeholder URL.
  prototype,

  /// A local backend reached over ADB reverse (`http://localhost:3000`) or an
  /// HTTPS test server. Never falls back to mock data.
  development,

  /// The future public release: HTTPS to a real host, release build only.
  production;

  static AppMode parse(String value) => AppMode.values.firstWhere(
    (mode) => mode.name == value,
    orElse: () => throw const FormatException('Invalid SARTHI_MODE'),
  );

  /// True when screens read and write through the backend API.
  bool get usesBackend => this != AppMode.prototype;
}

/// Compile-time configuration. Release builds fail closed without an HTTPS
/// API; backend-connected modes fail closed with a placeholder address.
class AppConfig {
  AppConfig({
    required String apiBaseUrl,
    required this.isProduction,
    this.mode = AppMode.prototype,
  }) : apiBaseUrl = _validatedUrl(apiBaseUrl, isProduction, mode);

  static const localApiBaseUrl = 'http://localhost:3000';
  static const environmentApiBaseUrl = String.fromEnvironment(
    'SARTHI_API_BASE_URL',
    defaultValue: localApiBaseUrl,
  );
  static const environmentMode = String.fromEnvironment(
    'SARTHI_MODE',
    defaultValue: 'prototype',
  );
  static const productionBuild = bool.fromEnvironment('dart.vm.product');

  /// Reserved for documentation and testing (RFC 2606); it never resolves.
  static const placeholderTopLevelDomain = '.invalid';

  final String apiBaseUrl;
  final bool isProduction;
  final AppMode mode;

  factory AppConfig.fromEnvironment() => AppConfig(
    apiBaseUrl: environmentApiBaseUrl,
    isProduction: productionBuild,
    mode: AppMode.parse(environmentMode),
  );

  static String _validatedUrl(String value, bool isProduction, AppMode mode) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const FormatException('Invalid SARTHI_API_BASE_URL');
    }
    if (isProduction && uri.scheme != 'https') {
      throw StateError('Production API URL must use HTTPS');
    }
    final host = uri.host.toLowerCase();
    if (mode.usesBackend) {
      if (host.endsWith(placeholderTopLevelDomain)) {
        throw StateError('A backend-connected build needs a real API address');
      }
      // Debug builds allow cleartext only to localhost (ADB reverse; see
      // debug_network_security_config.xml); everything else is HTTPS.
      if (uri.scheme == 'http' && host != 'localhost') {
        throw StateError('Cleartext HTTP is allowed only for localhost');
      }
    }
    if (mode == AppMode.production) {
      if (!isProduction) {
        throw StateError('Production mode needs a release build');
      }
      if (host == 'localhost' || host == '127.0.0.1') {
        throw StateError('Production mode cannot use a local API');
      }
    }
    return uri.toString();
  }
}
