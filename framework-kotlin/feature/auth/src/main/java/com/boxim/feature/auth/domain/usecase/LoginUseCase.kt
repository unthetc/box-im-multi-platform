package com.boxim.feature.auth.domain.usecase

import com.boxim.core.common.manager.TokenManager
import com.boxim.core.common.result.Result
import com.boxim.core.network.model.auth.LoginResponse
import com.boxim.feature.auth.domain.repository.AuthRepository
import javax.inject.Inject

class LoginUseCase @Inject constructor(
    private val authRepository: AuthRepository,
    private val tokenManager: TokenManager
) {
/**
 /**
  /**
   /**
    /**
     /**
      * @param userName 用户名
      * @param password 密码
      * @param rememberPassword 是否记住密码
      */
suspend operator fun invoke(
        userName: String,
        password: String,
        rememberPassword: Boolean = false
    ): Result<LoginResponse> {
        val result = authRepository.login(userName, password)
        
        // 登录成功后保存凭据
        if (result is Result.Success && rememberPassword) {
            tokenManager.saveCredentials(userName, password)
        }
        
        return result
    }
}
