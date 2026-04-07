import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/platform/background_worker_lock_api.g.dart',
    kotlinOut: 'android/app/src/main/kotlin/com/picstouch/app/background/BackgroundWorkerLock.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.picstouch.app.background', includeErrorClass: false),
    dartOptions: DartOptions(),
    dartPackageName: 'picstouch_mobile',
  ),
)
@HostApi()
abstract class BackgroundWorkerLockApi {
  void lock();

  void unlock();
}
