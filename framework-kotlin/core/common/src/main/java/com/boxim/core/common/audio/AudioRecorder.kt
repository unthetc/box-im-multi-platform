package com.boxim.core.common.audio

import android.content.Context
import android.media.MediaRecorder
import android.os.Build
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File

class AudioRecorder(private val context: Context) {

    private var mediaRecorder: MediaRecorder? = null
    private var outputFile: File? = null
    private var startTime: Long = 0
    private var isRecording = false

    suspend fun start(): File = withContext(Dispatchers.IO) {
        if (isRecording) {
            throw IllegalStateException("Already recording")
        }

        // 创建输出文件
        val file = File(context.cacheDir, "voice_${System.currentTimeMillis()}.m4a")
        outputFile = file

        // 初始化 MediaRecorder
        mediaRecorder = createMediaRecorder().apply {
            setAudioSource(MediaRecorder.AudioSource.MIC)
            setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            setAudioSamplingRate(44100)
            setAudioEncodingBitRate(96000)
            setOutputFile(file.absolutePath)

            prepare()
            start()
        }

        startTime = System.currentTimeMillis()
        isRecording = true
        file
    }

    suspend fun stop(): AudioRecordResult = withContext(Dispatchers.IO) {
        if (!isRecording) {
            throw IllegalStateException("Not recording")
        }

        val duration = ((System.currentTimeMillis() - startTime) / 1000).toInt()

        try {
            mediaRecorder?.apply {
                stop()
                release()
            }
        } catch (e: Exception) {
            // 录音时间太短可能会抛异常
        }

        mediaRecorder = null
        isRecording = false

        val file = outputFile ?: throw IllegalStateException("Output file is null")
        outputFile = null

        AudioRecordResult(file, duration)
    }

suspend fun cancel() = withContext(Dispatchers.IO) {
        if (!isRecording) return@withContext

        try {
            mediaRecorder?.apply {
                stop()
                release()
            }
        } catch (e: Exception) {
            // 忽略异常
        }

        mediaRecorder = null
        isRecording = false

        // 删除录音文件
        outputFile?.delete()
        outputFile = null
    }


    fun release() {
        try {
            mediaRecorder?.release()
        } catch (e: Exception) {
            // 忽略
        }
        mediaRecorder = null
        isRecording = false
        outputFile = null
    }

@Suppress("DEPRECATION")
    private fun createMediaRecorder(): MediaRecorder {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            MediaRecorder(context)
        } else {
            MediaRecorder()
        }
    }
}

data class AudioRecordResult(
    val file: File, // 录音文件


    val duration: Int // 时长

)

