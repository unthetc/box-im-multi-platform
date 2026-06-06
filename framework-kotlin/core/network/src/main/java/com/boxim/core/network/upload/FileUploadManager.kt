package com.boxim.core.network.upload

import android.content.Context
import android.net.Uri
import com.boxim.core.network.api.FileApi
import com.boxim.core.network.model.file.FileUploadResponse
import com.boxim.core.network.model.file.VideoUploadResponse
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.MediaType.Companion.toMediaTypeOrNull
import okhttp3.MultipartBody
import okhttp3.RequestBody.Companion.asRequestBody
import okhttp3.RequestBody.Companion.toRequestBody
import java.io.File
import javax.inject.Inject
import javax.inject.Singleton

class FileUploadManager @Inject constructor(
    @ApplicationContext private val context: Context,
    private val fileApi: FileApi
) {
/**
 /**
  /**
   /**
    /**
     /**
      * @param isPermanent 是否永久保存
      * @param thumbSize 缩略图尺寸，默认50
      */
suspend fun uploadImage(
        file: File,
        isPermanent: Boolean = false,
        thumbSize: Int = 50
    ): Result<FileUploadResponse> {
        return withContext(Dispatchers.IO) {
            try {
                val requestBody = file.asRequestBody("image/*".toMediaTypeOrNull())
                val part = MultipartBody.Part.createFormData("file", file.name, requestBody)
                val response = fileApi.uploadImage(part, isPermanent, thumbSize)
                
                if (response.isSuccess && response.data != null) {
                    Result.success(response.data)
                } else {
                    Result.failure(Exception(response.message ?: "上传失败"))
                }
            } catch (e: Exception) {
                Result.failure(e)
            }
        }
    }

/**
 /**
  /**
   /**
    /**
     /**
      * @param isPermanent 是否永久保存
      * @param thumbSize 缩略图尺寸，默认50
      * @param onProgress 上传进度 0-100，用于聊天发送时展示进度条
      */
suspend fun uploadImage(
        uri: Uri,
        isPermanent: Boolean = false,
        thumbSize: Int = 50,
        onProgress: ((Int) -> Unit)? = null
    ): Result<FileUploadResponse> {
        return withContext(Dispatchers.IO) {
            try {
                val inputStream = context.contentResolver.openInputStream(uri)
                    ?: return@withContext Result.failure(Exception("Cannot open uri"))
                val bytes = inputStream.readBytes()
                inputStream.close()
                val fileName = "image_${System.currentTimeMillis()}.jpg"
                val requestBody = if (onProgress != null) {
                    ProgressRequestBody.wrap(bytes, "image/*".toMediaTypeOrNull(), onProgress)
                } else {
                    bytes.toRequestBody("image/*".toMediaTypeOrNull())
                }
                val part = MultipartBody.Part.createFormData("file", fileName, requestBody)
                val response = fileApi.uploadImage(part, isPermanent, thumbSize)
                if (response.isSuccess && response.data != null) {
                    Result.success(response.data)
                } else {
                    Result.failure(Exception(response.message ?: "上传失败"))
                }
            } catch (e: Exception) {
                Result.failure(e)
            }
        }
    }

suspend fun uploadImage(
        file: File,
        isPermanent: Boolean = false,
        thumbSize: Int = 50,
        onProgress: ((Int) -> Unit)? = null
    ): Result<FileUploadResponse> {
        return withContext(Dispatchers.IO) {
            try {
                val requestBody = if (onProgress != null) {
                    ProgressRequestBody.wrap(file, "image/*".toMediaTypeOrNull(), onProgress)
                } else {
                    file.asRequestBody("image/*".toMediaTypeOrNull())
                }
                val part = MultipartBody.Part.createFormData("file", file.name, requestBody)
                val response = fileApi.uploadImage(part, isPermanent, thumbSize)
                if (response.isSuccess && response.data != null) {
                    Result.success(response.data)
                } else {
                    Result.failure(Exception(response.message ?: "上传失败"))
                }
            } catch (e: Exception) {
                Result.failure(e)
            }
        }
    }

    suspend fun uploadVideo(
        file: File,
        onProgress: ((Int) -> Unit)? = null
    ): Result<VideoUploadResponse> {
        return withContext(Dispatchers.IO) {
            try {
                val requestBody = if (onProgress != null) {
                    ProgressRequestBody.wrap(file, "video/*".toMediaTypeOrNull(), onProgress)
                } else {
                    file.asRequestBody("video/*".toMediaTypeOrNull())
                }
                val part = MultipartBody.Part.createFormData("file", file.name, requestBody)
                val response = fileApi.uploadVideo(part)
                if (response.isSuccess && response.data != null) {
                    Result.success(response.data)
                } else {
                    Result.failure(Exception(response.message))
                }
            } catch (e: Exception) {
                Result.failure(e)
            }
        }
    }

    suspend fun uploadVoice(file: File): Result<String> {
        return withContext(Dispatchers.IO) {
            try {
                val requestBody = file.asRequestBody("audio/mp3".toMediaTypeOrNull())
                val part = MultipartBody.Part.createFormData("file", file.name, requestBody)
                val response = fileApi.uploadVoice(part)
                
                if (response.isSuccess && response.data != null) {
                    Result.success(response.data)
                } else {
                    Result.failure(Exception(response.message))
                }
            } catch (e: Exception) {
                Result.failure(e)
            }
        }
    }

/**
 /**
  /**
   /**
    /**
     /**
      * 服务器返回的 data 是 URL 字符串
      * @param onProgress 上传进度 0-100，用于聊天发送时展示进度条
      */
suspend fun uploadFile(
        file: File,
        onProgress: ((Int) -> Unit)? = null
    ): Result<String> {
        return withContext(Dispatchers.IO) {
            try {
                val requestBody = if (onProgress != null) {
                    ProgressRequestBody.wrap(file, "application/octet-stream".toMediaTypeOrNull(), onProgress)
                } else {
                    file.asRequestBody("application/octet-stream".toMediaTypeOrNull())
                }
                val part = MultipartBody.Part.createFormData("file", file.name, requestBody)
                val response = fileApi.uploadFile(part)
                if (response.isSuccess && response.data != null) {
                    Result.success(response.data)
                } else {
                    Result.failure(Exception(response.message))
                }
            } catch (e: Exception) {
                Result.failure(e)
            }
        }
    }
}

