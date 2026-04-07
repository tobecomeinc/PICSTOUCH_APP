package com.picstouch.app.widget

import android.content.Context
import android.content.SharedPreferences

/**
 * Minimal shim for the HomeWidget plugin so widget classes can read the same
 * SharedPreferences without linking directly against the plugin artifact.
 */
object HomeWidgetCompat {
  private const val PREFERENCES = "HomeWidgetPreferences"
  const val TRIGGERED_FROM_HOME_WIDGET = "triggeredFromHomeWidget"

  fun getData(context: Context): SharedPreferences =
    context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
}
