package com.boxim.core.ui.util

import android.content.Context
import android.content.Intent
import android.webkit.MimeTypeMap
import androidx.core.content.FileProvider
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import com.boxim.core.ui.R

object FileOpenHelper {

suspend fun downloadAndOpenFile(
        context: Context,
        url: String,
        fileName: String
    ) {
        val safeUrl = url.trim()
        if (safeUrl.isEmpty()) throw IllegalArgumentException("url is empty")
        val safeFileName = fileName.trim().ifEmpty { "file" }

        val cacheDir = File(context.cacheDir, "files").apply { if (!exists()) mkdirs() }
        val localFile = File(cacheDir, safeFileName)

        if (!localFile.exists() || localFile.length() == 0L) {
            val connection = (URL(safeUrl).openConnection() as HttpURLConnection).apply {
                connectTimeout = 30000
                readTimeout = 30000
                connect()
            }

            if (connection.responseCode != HttpURLConnection.HTTP_OK) {
                throw IllegalStateException("download failed: http ${connection.responseCode}")
            }

            connection.inputStream.use { input ->
                localFile.outputStream().use { output ->
                    input.copyTo(output)
                }
            }
        }

        openFile(context, localFile, safeFileName)
    }

    private fun openFile(context: Context, file: File, fileName: String) {
        val mimeType = getMimeType(fileName)
        val uri = FileProvider.getUriForFile(
            context,
            "${context.packageName}.fileprovider",
            file
        )

        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, mimeType)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }

        if (intent.resolveActivity(context.packageManager) != null) {
            context.startActivity(intent)
        } else {
            val chooser = Intent.createChooser(intent, context.getString(R.string.open_file)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(chooser)
        }
    }

    private fun getMimeType(fileName: String): String {
        val extension = fileName.substringAfterLast('.', "").lowercase()
        if (extension.isBlank()) return "*/*"

        // 优先使用 Android 内置 MIME map
        MimeTypeMap.getSingleton().getMimeTypeFromExtension(extension)?.let { mapped ->
            if (mapped.isNotBlank()) return mapped
        }

        return when (extension) {
            "pdf" -> "application/pdf"
            "doc" -> "application/msword"
            "docx" -> "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
            "xls" -> "application/vnd.ms-excel"
            "xlsx" -> "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
            "ppt" -> "application/vnd.ms-powerpoint"
            "pptx" -> "application/vnd.openxmlformats-officedocument.presentationml.presentation"
            "txt" -> "text/plain"
            "zip" -> "application/zip"
            "rar" -> "application/x-rar-compressed"
            "7z" -> "application/x-7z-compressed"
            "mp3" -> "audio/mpeg"
            "mp4" -> "video/mp4"
            "jpg", "jpeg" -> "image/jpeg"
            "png" -> "image/png"
            "gif" -> "image/gif"
            "apk" -> "application/vnd.android.package-archive"
            else -> "*/*"
        }
    }
}

