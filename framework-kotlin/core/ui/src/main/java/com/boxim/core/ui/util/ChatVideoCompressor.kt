package com.boxim.core.ui.util

import android.content.Context
import android.net.Uri
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.Transformer
import java.io.File
import kotlin.coroutines.resume
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext

@OptIn(UnstableApi::class)
object ChatVideoCompressor {

    const val MAX_SIZE_BYTES: Long = 50L * 1024 * 1024

suspend fun compressIfNeeded(context: Context, input: File): Result<File> =
        withContext(Dispatchers.IO) {
            runCatching {
                if (input.length() <= MAX_SIZE_BYTES &&
                    input.extension.equals("mp4", ignoreCase = true)
                ) {
                    input
                } else {
                    // Transformer 须在主线程创建/启动
                    withContext(Dispatchers.Main) { transcodeToMp4(context, input) }
                }
            }
        }

    private suspend fun transcodeToMp4(context: Context, input: File): File =
        suspendCancellableCoroutine { cont ->
            val output = File(context.cacheDir, "video_compressed_${System.currentTimeMillis()}.mp4")
            output.delete()

            val mediaItem = MediaItem.fromUri(Uri.fromFile(input))
            val edited = EditedMediaItem.Builder(mediaItem).build()

            val transformer =
                Transformer.Builder(context)
                    .setVideoMimeType(MimeTypes.VIDEO_H264)
                    .setAudioMimeType(MimeTypes.AUDIO_AAC)
                    .addListener(
                        object : Transformer.Listener {
                            override fun onCompleted(
                                composition: Composition,
                                exportResult: ExportResult,
                            ) {
                                if (cont.isActive) {
                                    cont.resume(output)
                                }
                            }

                            override fun onError(
                                composition: Composition,
                                exportResult: ExportResult,
                                cause: ExportException,
                            ) {
                                if (output.exists()) output.delete()
                                if (cont.isActive) {
                                    cont.resumeWith(kotlin.Result.failure(cause))
                                }
                            }
                        },
                    )
                    .build()

            cont.invokeOnCancellation {
                runCatching { transformer.cancel() }
                if (output.exists()) output.delete()
            }

            transformer.start(edited, output.absolutePath)
        }
}
