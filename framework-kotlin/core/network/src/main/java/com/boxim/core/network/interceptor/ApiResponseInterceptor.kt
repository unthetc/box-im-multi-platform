package com.boxim.core.network.interceptor

import android.util.Log
import com.boxim.core.common.manager.TokenManager
import com.boxim.core.network.BuildConfig
import com.boxim.core.network.model.ApiResponse
import com.boxim.core.network.model.RefreshTokenResponse
import com.squareup.moshi.Moshi
import com.squareup.moshi.Types
import kotlinx.coroutines.runBlocking
import okhttp3.Interceptor
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import okhttp3.Response
import okhttp3.ResponseBody.Companion.toResponseBody
import org.json.JSONObject
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class ApiResponseInterceptor @Inject constructor(
    private val tokenManager: TokenManager,
    private val moshi: Moshi
) : Interceptor {

    companion object {
        private const val TAG = "ApiResponseInterceptor"
        private const val CODE_UNAUTHORIZED = 401
        private const val CODE_NOT_LOGGED_IN = 400
    }

    @Volatile
    private var isRefreshing = false
    private val lock = Any()
    private val forceLogoutLock = Any()

    // 强制下线回调
    private var onForceLogout: (() -> Unit)? = null

    fun setForceLogoutCallback(callback: () -> Unit) {
        onForceLogout = callback
    }

    override fun intercept(chain: Interceptor.Chain): Response {
        val request = chain.request()
        val response = chain.proceed(request)

        // 只处理成功的 HTTP 响应
        if (!response.isSuccessful) {
            return response
        }

        // 读取响应体
        val responseBody = response.body ?: return response
        val bodyString = responseBody.string()

        // 尝试解析 code
        val code = try {
            JSONObject(bodyString).optInt("code", 200)
        } catch (e: Exception) {
            200
        }

        // 处理 401: token 无效或已过期
        if (code == CODE_UNAUTHORIZED) {
            Log.d(TAG, "Received code 401, attempting token refresh...")
            
            synchronized(lock) {
                if (isRefreshing) {
                    // 正在刷新中，直接返回原响应让上层处理
                    return createNewResponse(response, bodyString)
                }
                isRefreshing = true
            }

            try {
                val refreshToken = tokenManager.refreshToken
                if (refreshToken.isNullOrEmpty()) {
                    Log.d(TAG, "No refresh token, force logout")
                    triggerForceLogout()
                    return createNewResponse(response, bodyString)
                }

                // 尝试刷新 token
                val newTokens = refreshAccessToken(refreshToken)
                if (newTokens != null) {
                    Log.d(TAG, "Token refreshed successfully, retrying request...")
                    
                    // 保存新 token
                    runBlocking {
                        tokenManager.saveTokens(
                            accessToken = newTokens.accessToken,
                            refreshToken = newTokens.refreshToken,
                            accessTokenExpiresIn = newTokens.accessTokenExpiresIn
                        )
                    }

                    // 使用新 token 重试请求
                    response.close()
                    val newRequest = request.newBuilder()
                        .header("accessToken", newTokens.accessToken)
                        .build()
                    return chain.proceed(newRequest)
                } else {
                    Log.d(TAG, "Token refresh failed, force logout")
                    triggerForceLogout()
                }
            } finally {
                synchronized(lock) {
                    isRefreshing = false
                }
            }
        }

        // 处理 400: 未登录
        if (code == CODE_NOT_LOGGED_IN) {
            Log.d(TAG, "Received code 400 (not logged in), force logout")
            triggerForceLogout()
        }

        // 返回新的响应
        return createNewResponse(response, bodyString)
    }

    private fun refreshAccessToken(refreshToken: String): RefreshTokenResponse? {
        return try {
            val client = OkHttpClient.Builder()
                .build()

            val request = Request.Builder()
                .url("${BuildConfig.BASE_URL}/refreshToken")
                .put(ByteArray(0).toRequestBody(null, 0, 0))
                .header("refreshToken", refreshToken)
                .build()

            val response = client.newCall(request).execute()

            if (response.isSuccessful) {
                val body = response.body?.string() ?: return null

                // 解析响应
                val type = Types.newParameterizedType(
                    ApiResponse::class.java,
                    RefreshTokenResponse::class.java
                )
                val adapter = moshi.adapter<ApiResponse<RefreshTokenResponse>>(type)
                val apiResponse = adapter.fromJson(body)

                if (apiResponse?.code == 200) {
                    apiResponse.data
                } else {
                    null
                }
            } else {
                null
            }
        } catch (e: Exception) {
            Log.e(TAG, "Refresh token failed", e)
            null
        }
    }

    private fun triggerForceLogout() {
        // 幂等保护：当 token 已被清空时，不再重复发送 forceLogout 事件，避免 UI 反复跳转登录页
        val shouldNotify = synchronized(forceLogoutLock) {
            !tokenManager.accessToken.isNullOrEmpty()
        }
        runBlocking { tokenManager.clearTokens() }
        if (shouldNotify) {
            onForceLogout?.invoke()
        } else {
            Log.d(TAG, "skip duplicated force logout callback: token already cleared")
        }
    }

    private fun createNewResponse(response: Response, bodyString: String): Response {
        val contentType = response.body?.contentType() ?: "application/json".toMediaType()
        val newBody = bodyString.toResponseBody(contentType)
        return response.newBuilder()
            .body(newBody)
            .build()
    }
}
