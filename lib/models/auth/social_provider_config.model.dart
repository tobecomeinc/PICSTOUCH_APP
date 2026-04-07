class SocialProviderConfig {
  const SocialProviderConfig({
    required this.provider,
    required this.authorizeUrl,
    required this.clientId,
    required this.redirectUri,
    this.scope,
    this.requiresState = true,
    this.extraParams = const <String, String>{},
  });

  factory SocialProviderConfig.fromJson(Map<String, dynamic> json) {
    return SocialProviderConfig(
      provider: json['provider'] as String,
      authorizeUrl: json['authorizeUrl'] as String,
      clientId: json['clientId'] as String,
      redirectUri: json['redirectUri'] as String,
      scope: json['scope'] as String?,
      requiresState: json['requiresState'] as bool? ?? true,
      extraParams: (json['extraParams'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(key, value.toString()),
          ) ??
          const <String, String>{},
    );
  }

  final String provider;
  final String authorizeUrl;
  final String clientId;
  final String redirectUri;
  final String? scope;
  final bool requiresState;
  final Map<String, String> extraParams;
}
