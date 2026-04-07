import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/constants/constants.dart';
import 'package:picstouch_mobile/repositories/widget.repository.dart';
import 'package:logging/logging.dart';

final widgetServiceProvider = Provider((ref) {
  return WidgetService(ref.watch(widgetRepositoryProvider));
});

class WidgetService {
  final WidgetRepository _repository;
  final _log = Logger('WidgetService');

  WidgetService(this._repository);

  Future<void> writeCredentials(String serverURL, String sessionKey, String? customHeaders) async {
    try {
      await _repository.setAppGroupId(appShareGroupId);
    } catch (error, stackTrace) {
      _log.warning('home_widget setAppGroupId failed (ignored)', error, stackTrace);
    }

    try {
      await _repository.saveData(kWidgetServerEndpoint, serverURL);
      await _repository.saveData(kWidgetAuthToken, sessionKey);
    } catch (error, stackTrace) {
      _log.warning('home_widget saveData failed (ignored)', error, stackTrace);
    }

    if (customHeaders != null && customHeaders.isNotEmpty) {
      try {
        await _repository.saveData(kWidgetCustomHeaders, customHeaders);
      } catch (error, stackTrace) {
        _log.warning('home_widget saveData(customHeaders) failed (ignored)', error, stackTrace);
      }
    }

    // wait 3 seconds to ensure the widget is updated, dont block
    Future.delayed(const Duration(seconds: 3), refreshWidgets);
  }

  Future<void> clearCredentials() async {
    try {
      await _repository.setAppGroupId(appShareGroupId);
    } catch (error, stackTrace) {
      _log.warning('home_widget setAppGroupId failed (ignored)', error, stackTrace);
    }

    try {
      await _repository.saveData(kWidgetServerEndpoint, "");
      await _repository.saveData(kWidgetAuthToken, "");
      await _repository.saveData(kWidgetCustomHeaders, "");
    } catch (error, stackTrace) {
      _log.warning('home_widget clear saveData failed (ignored)', error, stackTrace);
    }

    // wait 3 seconds to ensure the widget is updated, dont block
    Future.delayed(const Duration(seconds: 3), refreshWidgets);
  }

  Future<void> refreshWidgets() async {
    for (final (iOSName, androidName) in kWidgetNames) {
      try {
        await _repository.refresh(iOSName, androidName);
      } catch (error, stackTrace) {
        _log.warning('home_widget refresh failed (ignored)', error, stackTrace);
      }
    }
  }
}
