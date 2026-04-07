import 'dart:io';
import 'dart:math' as math;

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/constants/constants.dart';
import 'package:picstouch_mobile/models/app_version.model.dart';
import 'package:picstouch_mobile/repositories/app_version.repository.dart';
import 'package:logging/logging.dart';
import 'package:package_info_plus/package_info_plus.dart';

final appVersionServiceProvider = Provider((ref) => AppVersionService(ref.watch(appVersionRepositoryProvider)));

class AppUpdateCheckResult {
  const AppUpdateCheckResult({
    required this.shouldUpdate,
    this.latestVersion,
    this.latestBuildNumber,
    this.storeUrl,
    this.fallbackStoreUrl,
  });

  final bool shouldUpdate;
  final String? latestVersion;
  final String? latestBuildNumber;
  final Uri? storeUrl;
  final Uri? fallbackStoreUrl;
}

class AppVersionService {
  AppVersionService(this._repository);

  final AppVersionRepository _repository;
  final _log = Logger('AppVersionService');

  Future<AppUpdateCheckResult> checkForUpdate() async {
    try {
      final latest = await _repository.fetchLatest();
      if (latest == null) {
        return const AppUpdateCheckResult(shouldUpdate: false);
      }

      final package = await PackageInfo.fromPlatform();
      final platformVersion = Platform.isAndroid ? latest.androidVersion : Platform.isIOS ? latest.iosVersion : null;
      final platformBuild = Platform.isAndroid ? latest.androidBuildNumber : Platform.isIOS ? latest.iosBuildNumber : null;
      final shouldUpdate =
          _shouldUpdate(latestVersion: platformVersion, latestBuildNumber: platformBuild, package: package);
      _log.info(
        '[app-version] fetched latest: '
        'android=${latest.androidVersion}+${latest.androidBuildNumber}, '
        'ios=${latest.iosVersion}+${latest.iosBuildNumber}, '
        'windows=${latest.windowsVersion}, hub=${latest.version} (${latest.revision}), '
        'updatedAt=${latest.updatedAt}; '
        'current=${package.version}+${package.buildNumber} => shouldUpdate=$shouldUpdate',
      );

      return AppUpdateCheckResult(
        shouldUpdate: shouldUpdate,
        latestVersion: platformVersion ?? latest.version,
        latestBuildNumber: platformBuild,
        storeUrl: _storeUrl(package, useMarketScheme: true),
        fallbackStoreUrl: _storeUrl(package, useMarketScheme: false),
      );
    } catch (error, stackTrace) {
      _log.warning('Failed to check app version', error, stackTrace);
      return const AppUpdateCheckResult(shouldUpdate: false);
    }
  }

  bool _shouldUpdate({required String? latestVersion, required String? latestBuildNumber, required PackageInfo package}) {
    final targetBuild = latestBuildNumber?.trim();
    final currentBuildNumber = int.tryParse(package.buildNumber.trim());
    final targetBuildNumber = targetBuild != null && targetBuild.isNotEmpty ? int.tryParse(targetBuild) : null;

    if (targetBuildNumber != null && currentBuildNumber != null) {
      return currentBuildNumber < targetBuildNumber;
    }

    if (targetBuild != null && targetBuild.isNotEmpty && currentBuildNumber == null) {
      return package.buildNumber.trim() != targetBuild;
    }

    if (latestVersion != null && latestVersion.isNotEmpty) {
      return _compareVersions(package.version, latestVersion) < 0;
    }

    return false;
  }

  int _compareVersions(String current, String target) {
    final currentParts = _versionParts(current);
    final targetParts = _versionParts(target);
    final limit = math.max(currentParts.length, targetParts.length);

    for (var i = 0; i < limit; i++) {
      final currentValue = i < currentParts.length ? currentParts[i] : 0;
      final targetValue = i < targetParts.length ? targetParts[i] : 0;
      if (currentValue == targetValue) continue;
      return currentValue.compareTo(targetValue);
    }

    return 0;
  }

  List<int> _versionParts(String value) {
    final segments = value.split('.');
    if (segments.isEmpty) {
      return [0];
    }

    return segments.map((segment) => int.tryParse(RegExp(r'\d+').firstMatch(segment)?.group(0) ?? '') ?? 0).toList();
  }

  Uri? _storeUrl(PackageInfo package, {required bool useMarketScheme}) {
    if (Platform.isAndroid) {
      final packageName = package.packageName;
      if (useMarketScheme) {
        return Uri.parse('market://details?id=$packageName');
      }
      return Uri.parse('https://play.google.com/store/apps/details?id=$packageName');
    }

    if (Platform.isIOS) {
      if (kIosAppStoreId.isNotEmpty) {
        final path = 'id$kIosAppStoreId';
        return Uri.parse(useMarketScheme ? 'itms-apps://itunes.apple.com/app/$path' : 'https://apps.apple.com/app/$path');
      }

      final searchTerm = Uri.encodeComponent(package.appName);
      return Uri.parse('https://apps.apple.com/search?term=$searchTerm');
    }

    return null;
  }
}
