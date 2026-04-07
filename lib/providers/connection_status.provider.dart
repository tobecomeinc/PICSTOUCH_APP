import 'package:easy_localization/easy_localization.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/providers/api.provider.dart';
import 'package:picstouch_mobile/providers/websocket.provider.dart';
import 'package:picstouch_mobile/services/api.service.dart';
import 'package:openapi/api.dart';

class ConnectionStatusState {
  final bool websocketConnected;
  final bool isChecking;
  final DateTime? lastCheckedAt;
  final String? lastError;
  final bool? lastCheckSucceeded;

  const ConnectionStatusState({
    required this.websocketConnected,
    this.isChecking = false,
    this.lastCheckedAt,
    this.lastError,
    this.lastCheckSucceeded,
  });

  ConnectionStatusState copyWith({
    bool? websocketConnected,
    bool? isChecking,
    DateTime? lastCheckedAt,
    String? lastError,
    bool? lastCheckSucceeded,
  }) {
    return ConnectionStatusState(
      websocketConnected: websocketConnected ?? this.websocketConnected,
      isChecking: isChecking ?? this.isChecking,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
      lastError: lastError,
      lastCheckSucceeded: lastCheckSucceeded ?? this.lastCheckSucceeded,
    );
  }
}

class ConnectionStatusNotifier extends StateNotifier<ConnectionStatusState> {
  ConnectionStatusNotifier(this._apiService, {required bool initialConnection})
      : super(ConnectionStatusState(websocketConnected: initialConnection));

  final ApiService _apiService;

  void updateWebsocket(bool isConnected) {
    state = state.copyWith(websocketConnected: isConnected);
  }

  Future<void> checkConnection() async {
    if (state.isChecking) {
      return;
    }
    state = state.copyWith(isChecking: true, lastError: null);
    try {
      await _apiService.serverInfoApi.pingServer().timeout(const Duration(seconds: 5));
      state = state.copyWith(
        isChecking: false,
        lastCheckedAt: DateTime.now(),
        lastError: null,
        lastCheckSucceeded: true,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        isChecking: false,
        lastCheckedAt: DateTime.now(),
        lastError: e.message ?? 'common_server_error'.tr(),
        lastCheckSucceeded: false,
      );
    } catch (_) {
      state = state.copyWith(
        isChecking: false,
        lastCheckedAt: DateTime.now(),
        lastError: 'common_server_error'.tr(),
        lastCheckSucceeded: false,
      );
    }
  }
}

final connectionStatusProvider =
    StateNotifierProvider<ConnectionStatusNotifier, ConnectionStatusState>((ref) {
  final websocketState = ref.read(websocketProvider);
  final notifier = ConnectionStatusNotifier(
    ref.watch(apiServiceProvider),
    initialConnection: websocketState.isConnected,
  );
  ref.listen<WebsocketState>(websocketProvider, (_, next) {
    notifier.updateWebsocket(next.isConnected);
  });
  return notifier;
});
