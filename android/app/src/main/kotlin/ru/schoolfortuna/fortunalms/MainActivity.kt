package ru.schoolfortuna.fortunalms

import android.webkit.CookieManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "ru.schoolfortuna.lms/cookies",
        )
        channel.setMethodCallHandler { call, result ->
            val cookies = CookieManager.getInstance()
            val origin = call.argument<String>("origin") ?: "https://lms.school-fortuna.ru/"
            when (call.method) {
                "readCookies" -> {
                    val value = cookies.getCookie(origin) ?: ""
                    println("[FortunaCookies] read origin=$origin len=${value.length}")
                    result.success(value)
                }
                "writeCookies" -> {
                    val header = call.argument<String>("header") ?: ""
                    println("[FortunaCookies] write origin=$origin len=${header.length}")
                    if (header.isNotBlank()) {
                        cookies.setAcceptCookie(true)
                        for (part in header.split(";")) {
                            val pair = part.trim()
                            if (pair.contains("=")) {
                                cookies.setCookie(origin, "$pair; Path=/; Secure; SameSite=Lax")
                            }
                        }
                        cookies.flush()
                        println("[FortunaCookies] write done cookie=${cookies.getCookie(origin)?.length ?: -1}")
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
