class AppVersionInfo {
  const AppVersionInfo({
    required this.androidVersion,
    required this.androidBuildNumber,
    required this.iosVersion,
    required this.iosBuildNumber,
    required this.windowsVersion,
    required this.version,
    required this.revision,
    required this.lastImg,
    required this.updatedAt,
  });

  final String? androidVersion;
  final String? androidBuildNumber;
  final String? iosVersion;
  final String? iosBuildNumber;
  final String? windowsVersion;
  final String? version;
  final String? revision;
  final String? lastImg;
  final String? updatedAt;

  factory AppVersionInfo.fromJson(Map<String, dynamic> json) {
    return AppVersionInfo(
      androidVersion: json['androidVersion']?.toString(),
      androidBuildNumber: json['androidBuildNumber']?.toString(),
      iosVersion: json['iosVersion']?.toString(),
      iosBuildNumber: json['iosBuildNumber']?.toString(),
      windowsVersion: json['windowsVersion']?.toString(),
      version: json['version']?.toString(),
      revision: json['revision']?.toString(),
      lastImg: json['last_img']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}
