class AuthConfig {
  const AuthConfig({
    required this.enforce,
    required this.setupRequired,
    required this.providers,
    required this.auth0Enabled,
    this.auth0Domain,
    this.auth0ClientId,
    required this.minPasswordLength,
    required this.deploymentMode,
    required this.available,
  });

  factory AuthConfig.fromJson(Map<String, dynamic> json) {
    return AuthConfig(
      enforce: json['enforce'] as bool? ?? false,
      setupRequired: json['setupRequired'] as bool? ?? false,
      providers: (json['providers'] as List<dynamic>? ?? ['local'])
          .map((e) => e.toString())
          .toList(),
      auth0Enabled: json['auth0Enabled'] as bool? ?? false,
      auth0Domain: json['auth0Domain'] as String?,
      auth0ClientId: json['auth0ClientId'] as String?,
      minPasswordLength: json['minPasswordLength'] as int? ?? 10,
      deploymentMode: json['deploymentMode'] as String? ?? 'selfhost',
      available: true,
    );
  }

  factory AuthConfig.legacy() {
    return const AuthConfig(
      enforce: false,
      setupRequired: false,
      providers: [],
      auth0Enabled: false,
      minPasswordLength: 8,
      deploymentMode: 'legacy',
      available: false,
    );
  }

  final bool enforce;
  final bool setupRequired;
  final List<String> providers;
  final bool auth0Enabled;
  final String? auth0Domain;
  final String? auth0ClientId;
  final int minPasswordLength;
  final String deploymentMode;
  final bool available;
}
