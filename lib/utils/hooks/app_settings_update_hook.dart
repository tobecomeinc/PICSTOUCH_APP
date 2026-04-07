import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart' hide Store;
import 'package:picstouch_mobile/services/app_settings.service.dart';
import 'package:picstouch_mobile/entities/store.entity.dart';

ValueNotifier<T> useAppSettingsState<T>(AppSettingsEnum<T> key) {
  T getInitialValue() {
    final rawValue = Store.get(key.storeKey, key.defaultValue);
    if (key == AppSettingsEnum.tilesPerRow) {
      final clamped = (rawValue as int).clamp(2, 4) as T;
      if (clamped != rawValue) {
        Store.put(key.storeKey, clamped);
      }
      return clamped;
    }
    return rawValue;
  }

  final notifier = useState<T>(getInitialValue());

  // Listen to changes to the notifier and update app settings
  useValueChanged(notifier.value, (_, __) => Store.put(key.storeKey, notifier.value));

  return notifier;
}
