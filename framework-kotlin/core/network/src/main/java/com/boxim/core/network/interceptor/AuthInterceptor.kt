package com.boxim.core.network.interceptor

import com.boxim.core.common.manager.TokenManager
import okhttp3.Interceptor
import okhttp3.Response
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class AuthInterceptor @Inject constructor(
    private val tokenManager: TokenManager
) : Interceptor {

    override fun intercept(chain: Interceptor.Chain): Response {
        val originalRequest = chain.request()
        val path = originalRequest.url.encodedPath
        
        val accessToken = tokenManager.accessToken
        
        // captcha 相关接口不携带 accessToken
        val isCaptchaEndpoint =
            path.startsWith("/captcha/") || path.startsWith("/api/captcha/") || path.contains("/captcha/")

        val request = if (!isCaptchaEndpoint && !accessToken.isNullOrEmpty()) {
            originalRequest.newBuilder()
                .header("accessToken", accessToken)
                .build()
        } else {
            originalRequest
        }
        
        return chain.proceed(request)
    }
}

