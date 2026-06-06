package com.boxim.feature.auth.domain.usecase

import com.boxim.core.common.result.Result
import com.boxim.core.network.model.auth.RegisterRequest
import com.boxim.feature.auth.domain.repository.AuthRepository
import javax.inject.Inject

class RegisterUseCase @Inject constructor(
    private val authRepository: AuthRepository
) {
suspend operator fun invoke(request: RegisterRequest): Result<Unit> {
        // 验证
        if (request.userName.length < 4) {
            return Result.Error(Exception("用户名至少4个字符"))
        }
        if (request.password.length < 6) {
            return Result.Error(Exception("密码至少6个字符"))
        }
        
        return authRepository.register(request)
    }
    
suspend operator fun invoke(
        userName: String,
        nickName: String,
        password: String
    ): Result<Unit> {
        val request = RegisterRequest(
            userName = userName,
            password = password,
            nickName = nickName,
            mode = "username"
        )
        return invoke(request)
    }
}
