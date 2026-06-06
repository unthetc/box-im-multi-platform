package com.boxim.feature.auth.domain.repository

import com.boxim.core.common.result.Result
import com.boxim.core.network.model.auth.LoginResponse
import com.boxim.core.network.model.auth.RegisterRequest
import com.boxim.core.network.model.auth.UserInfoResponse

interface AuthRepository {

suspend fun login(userName: String, password: String): Result<LoginResponse>

suspend fun register(request: RegisterRequest): Result<Unit>

suspend fun refreshToken(): Result<Unit>

suspend fun logout()

suspend fun autoLogin(): Result<Unit>

suspend fun getUserInfo(): Result<UserInfoResponse>

    fun isLoggedIn(): Boolean

    fun isTokenExpired(): Boolean
}
