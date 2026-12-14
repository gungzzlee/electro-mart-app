package com.example.flutter_basics_real_project

import android.content.ContentValues
import android.content.Intent
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "gung_mart_admin/files"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "saveAndShareFile") {
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName") ?: "export.bin"
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    val shareAfterSave = call.argument<Boolean>("share") ?: true

                    if (bytes == null) {
                        result.error("INVALID_ARGS", "Data file kosong.", null)
                        return@setMethodCallHandler
                    }

                    try {
                        val savedPath = saveToDownloadsIfSupported(bytes, fileName, mimeType)
                        val exportDir = File(cacheDir, "exports").apply { mkdirs() }
                        val cacheFile = File(exportDir, fileName)
                        cacheFile.writeBytes(bytes)

                        if (shareAfterSave) {
                            val uri = FileProvider.getUriForFile(
                                this,
                                "$packageName.fileprovider",
                                cacheFile
                            )
                            val shareIntent = Intent(Intent.ACTION_SEND).apply {
                                type = mimeType
                                putExtra(Intent.EXTRA_STREAM, uri)
                                putExtra(Intent.EXTRA_SUBJECT, fileName)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(Intent.createChooser(shareIntent, "Bagikan / Buka $fileName"))
                        }

                        result.success(savedPath ?: cacheFile.absolutePath)
                    } catch (e: Exception) {
                        result.error("EXPORT_ERROR", e.message, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun saveToDownloadsIfSupported(
        bytes: ByteArray,
        fileName: String,
        mimeType: String
    ): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            return null
        }
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, fileName)
            put(MediaStore.Downloads.MIME_TYPE, mimeType)
            put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/GUNG_MART")
        }
        val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            ?: return null
        contentResolver.openOutputStream(uri)?.use { stream ->
            stream.write(bytes)
            stream.flush()
        }
        return "Download/GUNG_MART/$fileName"
    }
}
