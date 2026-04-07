package com.picstouch.app

import android.content.Context
import android.os.Build
import android.os.ext.SdkExtensions
import com.picstouch.app.background.BackgroundEngineLock
import com.picstouch.app.background.BackgroundWorkerApiImpl
import com.picstouch.app.background.BackgroundWorkerFgHostApi
import com.picstouch.app.background.BackgroundWorkerLockApi
import com.picstouch.app.connectivity.ConnectivityApi
import com.picstouch.app.connectivity.ConnectivityApiImpl
import com.picstouch.app.images.ThumbnailApi
import com.picstouch.app.images.ThumbnailsImpl
import com.picstouch.app.sync.NativeSyncApi
import com.picstouch.app.sync.NativeSyncApiImpl26
import com.picstouch.app.sync.NativeSyncApiImpl30
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterFragmentActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    registerPlugins(this, flutterEngine)
  }

  companion object {
    fun registerPlugins(ctx: Context, flutterEngine: FlutterEngine) {
      val messenger = flutterEngine.dartExecutor.binaryMessenger
      val backgroundEngineLockImpl = BackgroundEngineLock(ctx)
      BackgroundWorkerLockApi.setUp(messenger, backgroundEngineLockImpl)
      val nativeSyncApiImpl =
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R || SdkExtensions.getExtensionVersion(Build.VERSION_CODES.R) < 1) {
          NativeSyncApiImpl26(ctx)
        } else {
          NativeSyncApiImpl30(ctx)
        }
      NativeSyncApi.setUp(messenger, nativeSyncApiImpl)
      ThumbnailApi.setUp(messenger, ThumbnailsImpl(ctx))
      BackgroundWorkerFgHostApi.setUp(messenger, BackgroundWorkerApiImpl(ctx))
      ConnectivityApi.setUp(messenger, ConnectivityApiImpl(ctx))

      flutterEngine.plugins.add(BackgroundServicePlugin())
      flutterEngine.plugins.add(HttpSSLOptionsPlugin())
      flutterEngine.plugins.add(backgroundEngineLockImpl)
    }
  }
}
