package com.havlabs.havfc

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class UpdateFileProvider : FileProvider()

class MainActivity : FlutterActivity() {
    private data class PendingInstall(val apk: File, val result: MethodChannel.Result)

    private var pendingInstall: PendingInstall? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.havlabs.havfc/share")
            .setMethodCallHandler { call, result ->
                try {
                    val send = Intent(Intent.ACTION_SEND)
                    when (val content = call.arguments) {
                        is ByteArray -> {
                            val folder = File(cacheDir, "recaps").apply { mkdirs() }
                            folder.listFiles()?.filter { System.currentTimeMillis() - it.lastModified() > 86400000 }
                                ?.forEach { it.delete() }
                            val file = File.createTempFile("havfc-", ".png", folder)
                            file.writeBytes(content)
                            val uri = FileProvider.getUriForFile(this, "$packageName.updates", file)
                            send.type = "image/png"
                            send.putExtra(Intent.EXTRA_STREAM, uri)
                            send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        is String -> {
                            send.type = "text/plain"
                            send.putExtra(Intent.EXTRA_TEXT, content)
                        }
                        else -> throw IllegalArgumentException("Unsupported recap")
                    }
                    startActivity(Intent.createChooser(send, "Bagikan rekap"))
                    result.success(null)
                } catch (error: Exception) {
                    result.error("SHARE_FAILED", error.message, null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.havlabs.havfc/app_update")
            .setMethodCallHandler { call, result ->
                if (call.method == "installApk") {
                    requestInstall(call.argument<String>("path"), result)
                } else {
                    result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun requestInstall(path: String?, result: MethodChannel.Result) {
        if (pendingInstall != null) {
            result.error("INSTALL_BUSY", "An install permission request is pending", null)
            return
        }
        try {
            val apk = File(cacheDir.canonicalFile, "updates/update.apk")
            require(path != null && File(path).canonicalFile == apk && apk.isFile)
            require(packageManager.getPackageArchiveInfo(apk.path, 0)?.packageName == packageName)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                !packageManager.canRequestPackageInstalls()
            ) {
                pendingInstall = PendingInstall(apk, result)
                val settings = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.fromParts("package", packageName, null),
                )
                startActivityForResult(settings, INSTALL_SETTINGS_REQUEST)
                return
            }
            launchInstaller(apk, result)
        } catch (error: Exception) {
            pendingInstall = null
            result.error("INSTALL_FAILED", error.message, null)
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != INSTALL_SETTINGS_REQUEST) return
        val pending = pendingInstall ?: return
        pendingInstall = null
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                !packageManager.canRequestPackageInstalls()
            ) {
                pending.result.success("permissionDenied")
            } else {
                launchInstaller(pending.apk, pending.result)
            }
        } catch (error: Exception) {
            pending.result.error("INSTALL_FAILED", error.message, null)
        }
    }

    private fun launchInstaller(apk: File, result: MethodChannel.Result) {
        require(apk.isFile)
        val uri = FileProvider.getUriForFile(this, "$packageName.updates", apk)
        val intent = Intent(Intent.ACTION_VIEW)
            .setDataAndType(uri, "application/vnd.android.package-archive")
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        startActivity(intent)
        result.success("launched")
    }

    private companion object {
        const val INSTALL_SETTINGS_REQUEST = 7215
    }
}
