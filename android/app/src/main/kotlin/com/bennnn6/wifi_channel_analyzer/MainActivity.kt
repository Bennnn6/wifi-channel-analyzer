package com.bennnn6.wifi_channel_analyzer

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.wifi.WifiManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isWifiEnabled" -> result.success(isWifiEnabled())
                    "openLocationSettings" ->
                        result.success(openSettings(Settings.ACTION_LOCATION_SOURCE_SETTINGS))
                    "openWifiSettings" ->
                        result.success(openSettings(Settings.ACTION_WIFI_SETTINGS))
                    else -> result.notImplemented()
                }
            }
    }

    private fun isWifiEnabled(): Boolean {
        val wifi = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
        return wifi.isWifiEnabled
    }

    private fun openSettings(action: String): Boolean =
        try {
            startActivity(Intent(action))
            true
        } catch (_: ActivityNotFoundException) {
            false
        }

    private companion object {
        const val CHANNEL = "wifi_channel_analyzer/device"
    }
}
