package com.boxim.core.network.upload

import okhttp3.MediaType
import okhttp3.RequestBody
import okhttp3.RequestBody.Companion.asRequestBody
import okhttp3.RequestBody.Companion.toRequestBody
import okio.BufferedSink
import okio.ForwardingSink
import okio.buffer
import java.io.File
import java.io.IOException

class ProgressRequestBody(
    private val delegate: RequestBody,
    private val onProgress: (percent: Int) -> Unit
) : RequestBody() {

    override fun contentLength(): Long = delegate.contentLength()

    override fun contentType(): MediaType? = delegate.contentType()

    @Throws(IOException::class)
    override fun writeTo(sink: BufferedSink) {
        val contentLength = delegate.contentLength()
        val countingSink = object : ForwardingSink(sink) {
            var written = 0L
            override fun write(source: okio.Buffer, byteCount: Long) {
                super.write(source, byteCount)
                written += byteCount
                if (contentLength > 0) {
                    val percent = (100 * written / contentLength).toInt().coerceIn(0, 100)
                    onProgress(percent)
                }
            }
        }
        val buffered = countingSink.buffer()
        delegate.writeTo(buffered)
        buffered.flush()
    }

    companion object {
        fun wrap(
            file: File,
            contentType: MediaType?,
            onProgress: (Int) -> Unit
        ): RequestBody {
            val delegate = file.asRequestBody(contentType)
            return ProgressRequestBody(delegate, onProgress)
        }

        fun wrap(
            bytes: ByteArray,
            contentType: MediaType?,
            onProgress: (Int) -> Unit
        ): RequestBody {
            val delegate = bytes.toRequestBody(contentType)
            return ProgressRequestBody(delegate, onProgress)
        }
    }
}
