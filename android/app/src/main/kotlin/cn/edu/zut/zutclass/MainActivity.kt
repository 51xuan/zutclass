package cn.edu.zut.zutclass

import android.Manifest
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import android.webkit.CookieManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import cn.edu.zut.zutclass.reminder.ClassReminderScheduler
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        private const val REQ_POST_NOTIFICATIONS = 2048
    }

    private var pendingRoute: String? = null
    private var pendingSharedImage: String? = null
    private var navChannel: MethodChannel? = null
    private var pendingNotifPermResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIncomingIntent(intent, notifyFlutter = false)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIncomingIntent(intent, notifyFlutter = true)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_POST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotifPermResult?.success(granted)
            pendingNotifPermResult = null
        }
    }

    private fun handleIncomingIntent(intent: Intent?, notifyFlutter: Boolean) {
        if (intent == null) return

        val route = intent.getStringExtra("zut_route")
        if (!route.isNullOrBlank()) {
            pendingRoute = route
            if (notifyFlutter) {
                navChannel?.invokeMethod("onRoute", route)
            }
        }

        if (intent.action == Intent.ACTION_SEND && intent.type?.startsWith("image/") == true) {
            val sharedUri: Uri? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(Intent.EXTRA_STREAM)
            }
            if (sharedUri != null) {
                val cachedPath = copyUriToCache(sharedUri)
                if (cachedPath != null) {
                    pendingSharedImage = cachedPath
                    if (notifyFlutter) {
                        navChannel?.invokeMethod("onSharedImage", cachedPath)
                    }
                }
            }
        }
    }

    private fun copyUriToCache(uri: Uri): String? {
        return try {
            val outFile = File(cacheDir, "shared_elec_${System.currentTimeMillis()}.jpg")
            contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(outFile).use { output ->
                    input.copyTo(output)
                }
            } ?: return null
            outFile.absolutePath
        } catch (_: Throwable) {
            null
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        navChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "cn.edu.zut.zutclass/navigation",
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialRoute" -> {
                        val r = pendingRoute
                        pendingRoute = null
                        result.success(r)
                    }
                    "getInitialSharedImage" -> {
                        val img = pendingSharedImage
                        pendingSharedImage = null
                        result.success(img)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "cn.edu.zut.zutclass/ocr",
        ).setMethodCallHandler { call, result ->
            if (call.method == "recognizeText") {
                val path = call.argument<String>("path") ?: ""
                if (path.isBlank()) {
                    result.error("ARG_ERROR", "Missing image path", null)
                    return@setMethodCallHandler
                }
                try {
                    val uri = if (path.startsWith("content://") || path.startsWith("file://")) {
                        Uri.parse(path)
                    } else {
                        Uri.fromFile(File(path))
                    }
                    val image = InputImage.fromFilePath(applicationContext, uri)
                    val recognizer = TextRecognition.getClient(
                        ChineseTextRecognizerOptions.Builder().build(),
                    )
                    recognizer.process(image)
                        .addOnSuccessListener { visionText ->
                            recognizer.close()
                            result.success(visionText.text)
                        }
                        .addOnFailureListener { e ->
                            recognizer.close()
                            result.error("OCR_ERROR", e.message ?: "OCR failed", null)
                        }
                } catch (e: Throwable) {
                    result.error("OCR_ERROR", e.message ?: "OCR init failed", null)
                }
            } else {
                result.notImplemented()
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

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "cn.edu.zut.zutclass/reminders",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasPermission" -> {
                    result.success(ClassReminderScheduler.hasNotificationPermission(applicationContext))
                }
                "requestPermission" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                        ClassReminderScheduler.ensureChannel(applicationContext)
                        result.success(ClassReminderScheduler.hasNotificationPermission(applicationContext))
                    } else {
                        val granted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.POST_NOTIFICATIONS,
                        ) == PackageManager.PERMISSION_GRANTED
                        if (granted) {
                            ClassReminderScheduler.ensureChannel(applicationContext)
                            result.success(true)
                        } else {
                            pendingNotifPermResult?.success(false)
                            pendingNotifPermResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                REQ_POST_NOTIFICATIONS,
                            )
                        }
                    }
                }
                "scheduleReminders" -> {
                    @Suppress("UNCHECKED_CAST")
                    val rawList = call.argument<List<Map<String, Any?>>>("items") ?: emptyList()
                    val count = ClassReminderScheduler.scheduleAll(applicationContext, rawList)
                    result.success(count)
                }
                "cancelAll" -> {
                    ClassReminderScheduler.cancelAll(applicationContext)
                    result.success(true)
                }
                "sendTestNotification" -> {
                    val title = call.argument<String>("title") ?: "15 分钟后上课 · 高等数学"
                    val body = call.argument<String>("body") ?: "08:30-10:10 · 3号教学组团 302 · 第1-2节"
                    val subText = call.argument<String>("subText") ?: "中工课表 · 课前提醒测试"
                    ClassReminderScheduler.showNotification(
                        applicationContext,
                        7777,
                        title,
                        body,
                        subText,
                    )
                    result.success(true)
                }
                else -> result.notImplemented()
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
