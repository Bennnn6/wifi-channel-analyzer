package com.bennnn6.wifi_channel_analyzer

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.net.wifi.WifiManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.IOException

class MainActivity : FlutterActivity() {
    private class PendingSave(val content: String, val result: MethodChannel.Result)

    private var pendingSave: PendingSave? = null

    private val wifiManager: WifiManager
        get() = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isWifiEnabled" -> result.success(wifiManager.isWifiEnabled)
                    "openLocationSettings" ->
                        result.success(open(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)))
                    "openWifiSettings" ->
                        result.success(open(Intent(Settings.ACTION_WIFI_SETTINGS)))
                    "connection" -> result.success(readConnection())
                    "gateway" -> result.success(readGateway())
                    "localAddress" -> result.success(readLocalAddress())
                    "openRouterPage" -> result.success(openRouterPage())
                    "saveCsv" -> saveCsv(call, result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun openRouterPage(): Boolean {
        val gateway = readGateway() ?: return false
        return open(Intent(Intent.ACTION_VIEW, Uri.parse("http://$gateway")))
    }

    private fun open(intent: Intent): Boolean =
        try {
            startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        }

    // connectionInfo sudah deprecated, tetapi penggantinya berbasis callback dan
    // tidak memberi RSSI sewaktu-waktu. Nilainya tetap diisi selama ada izin lokasi.
    @Suppress("DEPRECATION")
    private fun readConnection(): Map<String, Any?>? {
        val info = wifiManager.connectionInfo ?: return null
        val bssid = info.bssid
        if (bssid == null || bssid == HIDDEN_BSSID) return null
        val ssid = info.ssid?.removeSurrounding("\"")
        return mapOf(
            "bssid" to bssid,
            "ssid" to ssid?.takeUnless { it.isEmpty() || it == UNKNOWN_SSID },
            "rssi" to info.rssi,
            "frequencyMhz" to info.frequency,
            "linkSpeedMbps" to info.linkSpeed,
        )
    }

    @Suppress("DEPRECATION")
    private fun readGateway(): String? = formatIpv4(wifiManager.dhcpInfo?.gateway)

    @Suppress("DEPRECATION")
    private fun readLocalAddress(): String? = formatIpv4(wifiManager.dhcpInfo?.ipAddress)

    /** Android menyimpan IPv4 sebagai Int dengan oktet pertama di byte terendah. */
    private fun formatIpv4(address: Int?): String? {
        if (address == null || address == 0) return null
        return (0..3).joinToString(".") { octet -> (address shr (octet * 8) and 0xFF).toString() }
    }

    private fun saveCsv(call: MethodCall, result: MethodChannel.Result) {
        val name = call.argument<String>("name")
        val content = call.argument<String>("content")
        if (name == null || content == null) {
            result.error("bad_arguments", "name dan content wajib diisi", null)
            return
        }
        if (pendingSave != null) {
            result.error("busy", "Dialog simpan masih terbuka", null)
            return
        }

        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("text/csv")
            .putExtra(Intent.EXTRA_TITLE, name)
        try {
            startActivityForResult(intent, SAVE_REQUEST)
            pendingSave = PendingSave(content, result)
        } catch (error: ActivityNotFoundException) {
            result.error("no_file_picker", error.message, null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE_REQUEST) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val pending = pendingSave ?: return
        pendingSave = null

        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            pending.result.success(false)
            return
        }
        try {
            writeText(uri, pending.content)
            pending.result.success(true)
        } catch (error: IOException) {
            pending.result.error("write_failed", error.message, null)
        }
    }

    private fun writeText(uri: Uri, content: String) {
        val stream = contentResolver.openOutputStream(uri, "wt")
            ?: throw IOException("File tidak bisa dibuka")
        stream.use { it.write(content.toByteArray()) }
    }

    private companion object {
        const val CHANNEL = "wifi_channel_analyzer/device"
        const val SAVE_REQUEST = 4201

        /** Nilai pengganti dari Android bila izin lokasi belum diberikan. */
        const val HIDDEN_BSSID = "02:00:00:00:00:00"
        const val UNKNOWN_SSID = "<unknown ssid>"
    }
}
