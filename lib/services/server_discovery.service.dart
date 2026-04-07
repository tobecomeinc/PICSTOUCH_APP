import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';

import 'package:picstouch_mobile/domain/models/store.model.dart';
import 'package:picstouch_mobile/entities/store.entity.dart';
import 'package:picstouch_mobile/repositories/network.repository.dart';
import 'package:picstouch_mobile/services/auth.service.dart';
import 'package:picstouch_mobile/providers/api.provider.dart';
import 'package:logging/logging.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'api.service.dart';

final serverDiscoveryServiceProvider = Provider((ref) {
  final service = ServerDiscoveryService(
    networkRepository: ref.watch(networkRepositoryProvider),
    authService: ref.watch(authServiceProvider),
    apiService: ref.watch(apiServiceProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

enum DiscoveryStatus { idle, scanning, connected, failed }

class ServerDiscoveryService {
  static const String _reviewInstanceCode = '9796950000';
  static const String _reviewServerUrl = 'https://picstouch.dcdev.kr';

  ServerDiscoveryService({
    required NetworkRepository networkRepository,
    required AuthService authService,
    required ApiService apiService,
  })  : _networkRepository = networkRepository,
        _authService = authService,
        _apiService = apiService;

  final NetworkRepository _networkRepository;
  final AuthService _authService;
  final ApiService _apiService;
  final _log = Logger('ServerDiscoveryService');
  final ValueNotifier<DiscoveryStatus> statusNotifier = ValueNotifier(DiscoveryStatus.idle);
  final ValueNotifier<String?> messageNotifier = ValueNotifier(null);

  bool _isDiscovering = false;
  Completer<bool>? _discoveryCompleter;
  Timer? _retryTimer;

  void dispose() {
    _retryTimer?.cancel();
  }

  Future<bool> triggerDiscovery({bool force = false}) async {
    if (_isDiscovering) {
      return _discoveryCompleter?.future ?? false;
    }

    _isDiscovering = true;
    _discoveryCompleter = Completer<bool>();
    statusNotifier.value = DiscoveryStatus.scanning;
    messageNotifier.value = '로컬 픽스터치 서버를 찾는 중입니다...';

    bool success = false;
    try {
      success = await _ensureConnection(force: force);
      if (!success) {
        statusNotifier.value = DiscoveryStatus.failed;
        messageNotifier.value = '서버를 찾을 수 없습니다. 같은 Wi-Fi인지 확인해 주세요.';
        _scheduleRetry();
      } else {
        statusNotifier.value = DiscoveryStatus.connected;
        _retryTimer?.cancel();
      }
      return success;
    } finally {
      _isDiscovering = false;
      _discoveryCompleter?.complete(success);
      _discoveryCompleter = null;
    }
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    _retryTimer = Timer(const Duration(seconds: 20), () {
      triggerDiscovery();
    });
  }

  Future<bool> _ensureConnection({bool force = false}) async {
    final instanceCode = (Store.tryGet(StoreKey.centralInstanceCode) ?? '')
        .toString()
        .replaceAll(RegExp(r'\D'), '')
        .trim();
    if (instanceCode == _reviewInstanceCode) {
      try {
        await _authService.validateServerUrl(_reviewServerUrl);
        statusNotifier.value = DiscoveryStatus.connected;
        messageNotifier.value = '심사용 서버 연결됨: picstouch.dcdev.kr';
        return true;
      } catch (error) {
        _log.warning('Review instance code detected but failed to connect to $_reviewServerUrl', error);
        // fallthrough to normal discovery
      }
    }

    if (!force && await _pingCurrentEndpoint()) {
      return true;
    }
    return _scanLocalNetwork();
  }

  Future<bool> _pingCurrentEndpoint() async {
    final endpoint = Store.tryGet(StoreKey.serverEndpoint);
    if (endpoint == null || endpoint.isEmpty) {
      return false;
    }
    try {
      await _apiService.serverInfoApi.pingServer().timeout(const Duration(seconds: 4));
      statusNotifier.value = DiscoveryStatus.connected;
      try {
        final host = Uri.parse(endpoint).host;
        messageNotifier.value = '픽스터치 서버 연결됨: $host';
      } catch (_) {}
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _scanLocalNetwork() async {
    final wifiIp = await _networkRepository.getWifiIp();
    if (wifiIp == null || !_isPrivateIp(wifiIp)) {
      _log.fine('Skipping discovery - wifi IP unavailable or not private ($wifiIp)');
      return false;
    }

    final parts = wifiIp.split('.');
    if (parts.length != 4) {
      return false;
    }
    final prefix = '${parts[0]}.${parts[1]}.${parts[2]}';

    final tried = <String>{};
    final preferredHosts = <String>[];

    final storedUrl = Store.tryGet(StoreKey.serverUrl);
    if (storedUrl != null && storedUrl.isNotEmpty) {
      try {
        preferredHosts.add(Uri.parse(storedUrl).host);
      } catch (_) {}
    }
    final storedEndpoint = Store.tryGet(StoreKey.serverEndpoint);
    if (storedEndpoint != null && storedEndpoint.isNotEmpty) {
      try {
        preferredHosts.add(Uri.parse(storedEndpoint).host);
      } catch (_) {}
    }

    for (final host in preferredHosts) {
      if (host.isEmpty || tried.contains(host)) {
        continue;
      }
      tried.add(host);
      if (await _attemptConnect(host)) {
        return true;
      }
    }

    for (var i = 2; i < 255; i++) {
      final host = '$prefix.$i';
      if (host == wifiIp || tried.contains(host)) {
        continue;
      }
      if (await _attemptConnect(host)) {
        return true;
      }
    }

    _log.fine('No Immich servers discovered on $prefix.0/24');
    return false;
  }

  Future<bool> _attemptConnect(String host) async {
    if (!await _isPortOpen(host, 2283, const Duration(milliseconds: 200))) {
      return false;
    }

    for (final scheme in ['http', 'https']) {
      final baseUrl = '$scheme://$host:2283';
      try {
        await _authService.validateServerUrl(baseUrl);
        _log.info('Immich server discovered at $baseUrl');
        statusNotifier.value = DiscoveryStatus.connected;
        messageNotifier.value = '픽스터치 서버 연결됨: $host';
        return true;
      } catch (error) {
        _log.fine('Host $baseUrl rejected: $error');
      }
    }
    return false;
  }

  Future<bool> _isPortOpen(String host, int port, Duration timeout) async {
    try {
      final socket = await Socket.connect(host, port, timeout: timeout);
      await socket.close();
      return true;
    } catch (_) {
      return false;
    }
  }

  bool _isPrivateIp(String ip) {
    final segments = ip.split('.');
    if (segments.length != 4) return false;
    final first = int.tryParse(segments[0]);
    final second = int.tryParse(segments[1]);
    if (first == null || second == null) return false;
    if (first == 10) return true;
    if (first == 172 && second >= 16 && second <= 31) return true;
    if (first == 192 && second == 168) return true;
    return false;
  }
}
