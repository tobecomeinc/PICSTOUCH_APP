package es.antonborri.home_widget

import android.content.Context
import android.content.SharedPreferences
import com.picstouch.app.widget.HomeWidgetCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin

/**
 * Minimal stub so the Android build can resolve the home_widget plugin.
 * The actual behavior proxies to [HomeWidgetCompat].
 */
class HomeWidgetPlugin : FlutterPlugin {
  override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {}
  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {}

  companion object {
    const val TRIGGERED_FROM_HOME_WIDGET = HomeWidgetCompat.TRIGGERED_FROM_HOME_WIDGET

    fun getData(context: Context): SharedPreferences = HomeWidgetCompat.getData(context)
  }
}
