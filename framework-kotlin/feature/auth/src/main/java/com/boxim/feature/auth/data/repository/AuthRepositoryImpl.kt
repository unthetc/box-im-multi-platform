package com.boxim.feature.auth.data.repository

import android.util.Log
import com.boxim.core.common.manager.TokenManager
import com.boxim.core.common.network.NetworkFailures
import com.boxim.core.common.result.Result
import com.boxim.core.common.state.AppStateManager
import com.boxim.core.network.websocket.WebSocketManager
import com.boxim.core.network.api.AuthApi
import com.boxim.core.network.model.auth.LoginRequest
import com.boxim.core.network.model.auth.LoginResponse
import com.boxim.core.network.model.auth.RegisterRequest
import com.boxim.core.network.model.auth.UserInfoResponse
import com.boxim.feature.auth.data.PushCidReporter
import com.boxim.feature.auth.domain.repository.AuthRepository
import javax.inject.Inject
import javax.inject.Singleton

private const val TAG = "BoxIM"

class AuthRepositoryImpl @Inject constructor(
    private val authApi: AuthApi,
    private val tokenManager: TokenManager,
    private val webSocketManager: WebSocketManager,
    private val appStateManager: AppStateManager,
    private val pushCidReporter: PushCidReporter
) : AuthRepository {

    override suspend fun login(userName: String, password: String): Result<LoginResponse> {
        Log.d(TAG, ">>> login called for user: $userName")
        return try {
            val response = authApi.login(LoginRequest(userName, password))
            val loginInfo = response.data
            
            if (response.code == 200 && loginInfo != null) {
                Log.d(TAG, ">>> Login API success, saving tokens...")
                // 1. 先保存 Token
                tokenManager.saveTokens(
                    accessToken = loginInfo.accessToken,
                    refreshToken = loginInfo.refreshToken,
                    accessTokenExpiresIn = loginInfo.accessTokenExpiresIn
                )
                
                // 2. 获取并保存用户信息
                Log.d(TAG, ">>> Getting user info...")
                val userInfoResult = getUserInfo()
                when (userInfoResult) {
                    is Result.Success -> {
                        val userInfo = userInfoResult.data
                        Log.d(TAG, ">>> Got user info: userId=${userInfo.id}, userName=${userInfo.userName}")
                        tokenManager.saveUserInfo(
                            userId = userInfo.id,
                            userName = userInfo.userName,
                            nickName = userInfo.nickName,
                            headImage = userInfo.headImage
                        )
                        Log.d(TAG, ">>> User info saved, verifying: userId=${tokenManager.userId}")
                    }
                    is Result.Error -> {
                        // getUserInfo 失败，从 JWT 中解析用户信息
                        Log.e(TAG, ">>> getUserInfo failed: ${userInfoResult.message}")
                        Log.d(TAG, ">>> Trying to parse user info from JWT...")
                        parseAndSaveUserInfoFromJwt(loginInfo.accessToken)
                    }
                    is Result.Loading -> {
                        Log.w(TAG, ">>> getUserInfo returned Loading, unexpected")
                    }
                }
                
                // 3. 登录成功后的 WebSocket 连接由上层触发
                // 显式登录场景下，这里可以安全地触发一次连接
                // - 使用最新 accessToken
                // - WebSocketManager 内部会在已连接/连接中时自行忽略重复调用
                Log.d(TAG, ">>> Login flow completed, userId=${tokenManager.userId}, connecting WebSocket...")
                webSocketManager.connect()
                syncPushCidAfterLogin()
                Result.Success(loginInfo)
            } else {
                Log.e(TAG, ">>> Login failed: ${response.message}")
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Log.e(TAG, ">>> Login exception", e)
            Result.Error(e, message = NetworkFailures.humanReadableMessage(e))
        }
    }
    
    private suspend fun parseAndSaveUserInfoFromJwt(accessToken: String) {
        try {
            // JWT 格式: header.payload.signature
            val parts = accessToken.split(".")
            if (parts.size != 3) {
                Log.e(TAG, ">>> Invalid JWT format")
                return
            }
            
            // Base64 解码 payload
            val payload = String(android.util.Base64.decode(parts[1], android.util.Base64.URL_SAFE))
            Log.d(TAG, ">>> JWT payload: $payload")
            
            // 简单解析 JSON
            // payload 格式: {"aud":"1239","exp":...,"info":"{\"nickName\":\"bk001\",\"terminal\":1,\"userId\":1239,\"userName\":\"bk001\"}"}
            val infoMatch = Regex("\"info\":\"(.+?)\"\\}").find(payload)
            if (infoMatch != null) {
                val infoJson = infoMatch.groupValues[1].replace("\\\"", "\"").replace("\\\\", "\\")
                Log.d(TAG, ">>> JWT info: $infoJson")
                
                val userIdMatch = Regex("\"userId\":(\\d+)").find(infoJson)
                val userNameMatch = Regex("\"userName\":\"([^\"]+)\"").find(infoJson)
                val nickNameMatch = Regex("\"nickName\":\"([^\"]+)\"").find(infoJson)
                
                val userId = userIdMatch?.groupValues?.get(1)?.toLongOrNull()
                val userName = userNameMatch?.groupValues?.get(1) ?: ""
                val nickName = nickNameMatch?.groupValues?.get(1) ?: userName
                
                if (userId != null) {
                    Log.d(TAG, ">>> Parsed from JWT: userId=$userId, userName=$userName, nickName=$nickName")
                    tokenManager.saveUserInfo(
                        userId = userId,
                        userName = userName,
                        nickName = nickName,
                        headImage = null
                    )
                    Log.d(TAG, ">>> User info saved from JWT, verifying: userId=${tokenManager.userId}")
                } else {
                    Log.e(TAG, ">>> Failed to parse userId from JWT")
                }
            } else {
                Log.e(TAG, ">>> Failed to find info in JWT payload")
            }
        } catch (e: Exception) {
            Log.e(TAG, ">>> Failed to parse JWT", e)
        }
    }

    override suspend fun register(request: RegisterRequest): Result<Unit> {
        return try {
            val response = authApi.register(request)
            
            if (response.code == 200) {
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e, message = NetworkFailures.humanReadableMessage(e))
        }
    }

    override suspend fun refreshToken(): Result<Unit> {
        val currentRefreshToken = tokenManager.refreshToken
            ?: return Result.Error(Exception("No refresh token"))
        
        return try {
            val response = authApi.refreshToken(currentRefreshToken)
            val tokenData = response.data
            
            if (response.code == 200 && tokenData != null) {
                tokenManager.saveTokens(
                    accessToken = tokenData.accessToken,
                    refreshToken = tokenData.refreshToken,
                    accessTokenExpiresIn = tokenData.accessTokenExpiresIn
                )
                Result.Success(Unit)
            } else {
                // 刷新失败，需要重新登录
                logout()
                Result.Error(Exception("Token refresh failed"))
            }
        } catch (e: Exception) {
            Result.Error(e, message = NetworkFailures.humanReadableMessage(e))
        }
    }

    override suspend fun logout() {
        Log.d(TAG, "[退出登录] AuthRepository.logout 开始")
        
        // 1. 断开 WebSocket
        webSocketManager.disconnect()
        Log.d(TAG, "[退出登录] WebSocket 已断开")

        try {
            pushCidReporter.removeOnLogout()
        } catch (_: Exception) {
        }
        
        // 2. 清除数据
        appStateManager.logout()
        Log.d(TAG, "[退出登录] 数据已清除")
        
        // 3. 清除 Token
        tokenManager.clearTokens()
        Log.d(TAG, "[退出登录] Token 已清除")
    }

    override suspend fun autoLogin(): Result<Unit> {
        Log.d(TAG, ">>> autoLogin called, isLoggedIn=${tokenManager.isLoggedIn}, userId=${tokenManager.userId}")
        
        if (!tokenManager.isLoggedIn) {
            Log.d(TAG, ">>> Not logged in, returning error")
            return Result.Error(Exception("Not logged in"))
        }
        
        // Token 过期则尝试刷新
        if (tokenManager.isTokenExpired) {
            Log.d(TAG, ">>> Token expired, refreshing...")
            val refreshResult = refreshToken()
            if (refreshResult is Result.Error) {
                return refreshResult
            }
        }
        
        // 验证用户账号状态并保存用户信息
        return try {
            Log.d(TAG, ">>> Getting user info...")
            val userInfoResult = getUserInfo()
            when (userInfoResult) {
                is Result.Success -> {
                    val userInfo = userInfoResult.data
                    if (userInfo.deleted || userInfo.isBanned) {
                        logout()
                        return Result.Error(Exception("账户已注销或被封禁"))
                    }
                    
                    // 保存用户信息
                    Log.d(TAG, ">>> Got user info: userId=${userInfo.id}, userName=${userInfo.userName}")
                    tokenManager.saveUserInfo(
                        userId = userInfo.id,
                        userName = userInfo.userName,
                        nickName = userInfo.nickName,
                        headImage = userInfo.headImage
                    )
                    Log.d(TAG, ">>> User info saved, verifying: userId=${tokenManager.userId}")
                }
                is Result.Error -> {
                    // getUserInfo 失败，尝试从 JWT 解析
                    Log.e(TAG, ">>> getUserInfo failed: ${userInfoResult.message}")
                    val accessToken = tokenManager.accessToken
                    if (accessToken != null) {
                        Log.d(TAG, ">>> Trying to parse user info from JWT...")
                        parseAndSaveUserInfoFromJwt(accessToken)
                    }
                }
                is Result.Loading -> {
                    Log.w(TAG, ">>> getUserInfo returned Loading, unexpected")
                }
            }
            
                // WebSocket 连接由上层根据场景决定何时触发
                Log.d(TAG, ">>> autoLogin completed, userId=${tokenManager.userId}")
                syncPushCidAfterLogin()
                Result.Success(Unit)
        } catch (e: Exception) {
            Log.e(TAG, ">>> autoLogin exception", e)
            Result.Error(e, message = NetworkFailures.humanReadableMessage(e))
        }
    }

    override suspend fun getUserInfo(): Result<UserInfoResponse> {
        return try {
            val response = authApi.getUserInfo()
            val userInfo = response.data
            
            if (response.code == 200 && userInfo != null) {
                Result.Success(userInfo)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e, message = NetworkFailures.humanReadableMessage(e))
        }
    }

    override fun isLoggedIn(): Boolean {
        return tokenManager.isLoggedIn
    }

    override fun isTokenExpired(): Boolean {
        return tokenManager.isTokenExpired
    }

    private suspend fun syncPushCidAfterLogin() {
        try {
            pushCidReporter.syncAfterLogin()
        } catch (_: Exception) {
        }
    }
}

