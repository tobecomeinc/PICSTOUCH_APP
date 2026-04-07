import 'dart:math';

import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/models/auth/social_provider_config.model.dart';
import 'package:picstouch_mobile/repositories/central_auth.repository.dart';
import 'package:logging/logging.dart';

final socialLoginFlowProvider = Provider((ref) => SocialLoginFlow(ref));

class SocialLoginFlow {
  SocialLoginFlow(this._ref);

  final Ref _ref;
  final _log = Logger('SocialLoginFlow');
  static const _charset = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  List<SocialProviderConfig>? _cachedConfigs;

  Future<SocialAuthResult?> authorize(String provider) async {
    final config = await _loadConfig(provider);
    if (config == null) {
      throw Exception('서버에 ${provider.toUpperCase()} 로그인 설정이 없습니다.');
    }

    final redirectUri = Uri.parse(config.redirectUri);
    final state = _randomState();
    final url = _buildAuthorizeUri(config, state, redirectUri.toString());
    // 서버는 최종적으로 app.picstouch 스킴으로 콜백을 내려줌
    const callbackScheme = 'app.picstouch';
    _log.info('Launching $provider OAuth flow: $url | callbackScheme=$callbackScheme');

    try {
      final callback = await FlutterWebAuth2.authenticate(url: url.toString(), callbackUrlScheme: callbackScheme);
      _log.info('Received $provider callback URI: $callback');
      final resultUri = Uri.parse(callback);
      final code = resultUri.queryParameters['code'] ?? resultUri.queryParameters['auth_code'];
      final returnedState = resultUri.queryParameters['state'];

      if (code == null || code.isEmpty) {
        throw Exception('인가 코드가 반환되지 않았습니다.');
      }

      if (config.requiresState && returnedState != state) {
        throw Exception('state 파라미터가 일치하지 않습니다. 다시 시도해 주세요.');
      }

      return SocialAuthResult(provider: provider, code: code, state: returnedState);
    } on Exception catch (error, stackTrace) {
      if (error is PlatformException) {
        _log.warning(
          'Social login PlatformException for $provider | code=${error.code} message=${error.message} details=${error.details}',
          error,
          stackTrace,
        );
        if (error.code == 'CANCELED') {
          return null;
        }
        rethrow;
      } else {
        _log.warning('Social login failed for $provider', error, stackTrace);
        final message = error.toString();
        if (message.contains('CANCELED') || message.contains('User canceled')) {
          return null;
        }
        rethrow;
      }
    }
  }

  Future<SocialProviderConfig?> _loadConfig(String provider) async {
    _cachedConfigs ??= await _ref.read(centralAuthRepositoryProvider).fetchSocialProviders();
    for (final config in _cachedConfigs!) {
      if (config.provider == provider) {
        return config;
      }
    }
    return null;
  }

  Uri _buildAuthorizeUri(SocialProviderConfig config, String state, String redirectUri) {
    final base = Uri.parse(config.authorizeUrl);
    final query = <String, String>{
      'response_type': 'code',
      'client_id': config.clientId,
      'redirect_uri': redirectUri,
      'state': state,
      if (config.scope != null && config.scope!.isNotEmpty) 'scope': config.scope!,
      ...config.extraParams,
    };
    return base.replace(queryParameters: {...base.queryParameters, ...query});
  }

  String _randomState() {
    final random = Random.secure();
    return String.fromCharCodes(Iterable.generate(32, (_) => _charset.codeUnitAt(random.nextInt(_charset.length))));
  }
}

class SocialAuthResult {
  const SocialAuthResult({required this.provider, required this.code, this.state});

  final String provider;
  final String code;
  final String? state;
}
