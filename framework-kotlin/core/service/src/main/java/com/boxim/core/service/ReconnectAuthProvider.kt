package com.boxim.core.service

import com.boxim.core.common.result.Result

interface ReconnectAuthProvider {
    fun isLoggedIn(): Boolean
    fun isTokenExpired(): Boolean
    suspend fun refreshToken(): Result<Unit>
}
