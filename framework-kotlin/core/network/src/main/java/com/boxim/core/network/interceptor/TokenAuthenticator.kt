package com.boxim.core.network.interceptor

import com.boxim.core.common.manager.TokenManager
import com.boxim.core.network.BuildConfig
import com.boxim.core.network.model.ApiResponse
import com.boxim.core.network.model.RefreshTokenResponse
import com.squareup.moshi.Moshi
import com.squareup.moshi.Types
import kotlinx.coroutines.runBlocking
import okhttp3.Authenticator
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import okhttp3.Response
import okhttp3.Route
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class TokenAuthenticator @Inject constructor(
    private val tokenManager: TokenManager,
    private val moshi: Moshi
) : Authenticator {

    @Volatile
    private var isRefreshing = false

    override fun authenticate(route: Route?, response: Response): Request? {
        // 只处理 401 错误
        if (response.code != 401) {
            return null
        }

        // 避免重复刷新
        synchronized(this) {
            if (isRefreshing) {
                return null
            }
            isRefreshing = true
        }

        try {
            val refreshToken = tokenManager.refreshToken
            if (refreshToken.isNullOrEmpty()) {
                // 没有 refreshToken，需要重新登录
                runBlocking { tokenManager.clearTokens() }
                return null
            }

            // 刷新 Token
            val newTokens = runBlocking { refreshAccessToken(refreshToken) }

            if (newTokens != null) {
                // 保存新 Token
                runBlocking {
                    tokenManager.saveTokens(
                        accessToken = newTokens.accessToken,
                        refreshToken = newTokens.refreshToken,
                        accessTokenExpiresIn = newTokens.accessTokenExpiresIn
                    )
                }

                // 使用新 Token 重试请求
                return response.request.newBuilder()
                    .header("accessToken", newTokens.accessToken)
                    .build()
            } else {
                // 刷新失败，清除 Token
                runBlocking { tokenManager.clearTokens() }
                return null
            }
        } finally {
            isRefreshing = false
        }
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
            e.printStackTrace()
            null
        }
    }
}
