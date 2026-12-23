package cn.edu.zut.zutclass

import android.content.ContentValues
import android.content.Intent
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import android.webkit.CookieManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private var pendingRoute: String? = null
    private var navChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pendingRoute = intent?.getStringExtra("zut_route")
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val route = intent.getStringExtra("zut_route")
        if (!route.isNullOrBlank()) {
            pendingRoute = route
            navChannel?.invokeMethod("onRoute", route)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        navChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "cn.edu.zut.zutclass/navigation",
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method == "getInitialRoute") {
                    val r = pendingRoute
                    pendingRoute = null
                    result.success(r)
                } else {
                    result.notImplemented()
                }
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "cn.edu.zut.zutclass/gallery",
        ).setMethodCallHandler { call, result ->
            if (call.method == "savePng") {
                val bytes = call.argument<ByteArray>("bytes")
                val filename = call.argument<String>("filename") ?: "zutclass.png"
                if (bytes == null) {
                    result.error("ARG_ERROR", "Missing PNG bytes", null)
                    return@setMethodCallHandler
                }
                try {
                    val saved = savePngToGallery(bytes, filename)
                    result.success(saved)
                } catch (e: Throwable) {
                    result.error("SAVE_ERROR", e.message ?: "Failed to save image", null)
                }
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "cn.edu.zut.zutclass/apps",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "launchApp" -> {
                    val pkg = call.argument<String>("packageName") ?: ""
                    result.success(launchByPackage(pkg))
                }
                "openDeepLink" -> {
                    val uris = call.argument<List<String>>("uris") ?: emptyList()
                    val fallbackPkg = call.argument<String>("fallbackPackage") ?: ""
                    var opened = false
                    for (rawUri in uris) {
                        if (rawUri.isBlank()) continue
                        try {
                            val viewIntent = Intent(Intent.ACTION_VIEW, Uri.parse(rawUri)).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                if (fallbackPkg.isNotBlank() &&
                                    !rawUri.startsWith("alipays://")
                                ) {
                                    setPackage(fallbackPkg)
                                }
                            }
                            startActivity(viewIntent)
                            opened = true
                            break
                        } catch (_: Throwable) {
                            // Retry without explicit package constraint in case handler uses an alias
                            try {
                                val genericIntent = Intent(Intent.ACTION_VIEW, Uri.parse(rawUri)).apply {
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(genericIntent)
                                opened = true
                                break
                            } catch (_: Throwable) {}
                        }
                    }
                    if (!opened && fallbackPkg.isNotBlank()) {
                        opened = launchByPackage(fallbackPkg)
                    }
                    result.success(opened)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "cn.edu.zut.zutclass/cookies",
        ).setMethodCallHandler { call, result ->
            if (call.method == "getCookies") {
                val url = call.argument<String>("url") ?: ""
                val cookie = if (url.isNotEmpty()) {
                    CookieManager.getInstance().getCookie(url) ?: ""
                } else {
                    ""
                }
                result.success(cookie)
            } else {
                result.notImplemented()
            }
        }
    }

    private fun launchByPackage(pkg: String): Boolean {
        if (pkg.isBlank()) return false
        val intent = packageManager.getLaunchIntentForPackage(pkg) ?: return false
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
        return true
    }

    private fun savePngToGallery(bytes: ByteArray, filename: String): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, filename)
                put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                put(
                    MediaStore.Images.Media.RELATIVE_PATH,
                    "${Environment.DIRECTORY_PICTURES}/ZUTClass",
                )
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
            val resolver = applicationContext.contentResolver
            val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("MediaStore insert failed")
            resolver.openOutputStream(uri)?.use { it.write(bytes) }
                ?: throw IllegalStateException("Unable to open output stream")
            values.clear()
            values.put(MediaStore.Images.Media.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
            return uri.toString()
        } else {
            @Suppress("DEPRECATION")
            val dir = File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES),
                "ZUTClass",
            )
            if (!dir.exists()) dir.mkdirs()
            val file = File(dir, filename)
            FileOutputStream(file).use { it.write(bytes) }
            MediaScannerConnection.scanFile(
                applicationContext,
                arrayOf(file.absolutePath),
                arrayOf("image/png"),
                null,
            )
            return file.absolutePath
        }
    }
}
