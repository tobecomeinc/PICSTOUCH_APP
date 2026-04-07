import 'dart:io';

import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final widgetRepositoryProvider = Provider((_) => const WidgetRepository());

class WidgetRepository {
  const WidgetRepository();

  Future<void> saveData(String key, String value) async {
    try {
      await HomeWidget.saveWidgetData<String>(key, value);
    } on MissingPluginException {
      return;
    }
  }

  Future<void> refresh(String iosName, String androidName) async {
    try {
      await HomeWidget.updateWidget(iOSName: iosName, qualifiedAndroidName: androidName);
    } on MissingPluginException {
      return;
    }
  }

  Future<void> setAppGroupId(String appGroupId) async {
    if (!Platform.isIOS) {
      return;
    }

    try {
      await HomeWidget.setAppGroupId(appGroupId);
    } on MissingPluginException {
      return;
    }
  }
}
