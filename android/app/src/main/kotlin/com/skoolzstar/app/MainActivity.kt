package com.skoolzstar.app

import android.net.ConnectivityManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Dart's HttpClient ignores the device proxy; hand it to Dart
        // (see lib/core/network/system_proxy.dart).
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.skoolzstar.app/system_proxy",
        ).setMethodCallHandler { call, result ->
            if (call.method == "getProxy") {
                result.success(readProxy())
            } else {
                result.notImplemented()
            }
        }
    }

    /** The active network's HTTP proxy as {host, port}, or null. */
    private fun readProxy(): Map<String, Any>? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val cm = getSystemService(ConnectivityManager::class.java)
            val info = cm?.defaultProxy
            if (info != null && !info.host.isNullOrBlank() && info.port > 0) {
                return mapOf("host" to info.host, "port" to info.port)
            }
        }
        // Older devices, or a proxy only exposed as JVM properties.
        val host = System.getProperty("https.proxyHost")
            ?: System.getProperty("http.proxyHost")
        val port = (System.getProperty("https.proxyPort")
            ?: System.getProperty("http.proxyPort"))?.toIntOrNull()
        if (!host.isNullOrBlank() && port != null && port > 0) {
            return mapOf("host" to host, "port" to port)
        }
        return null
    }
}
