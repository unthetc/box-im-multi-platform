package com.boxim.feature.profile.data

import android.util.Log
import com.boxim.core.common.manager.TokenManager
import com.boxim.core.common.result.Result
import com.boxim.core.common.state.AppStateManager
import com.boxim.core.network.api.ComplaintApi
import com.boxim.core.network.model.complaint.ComplaintImage
import com.boxim.core.network.model.complaint.ComplaintRequest
import com.boxim.core.network.api.RealNameAuthApi
import com.boxim.core.network.model.realname.RealNameAuthRequest
import com.boxim.core.network.api.UserApi
import com.boxim.core.network.model.UserRequests.ChangePasswordRequest
import com.boxim.core.network.websocket.WebSocketManager
import com.boxim.feature.profile.data.model.ComplaintInfo
import com.boxim.feature.profile.data.model.ComplaintInfoImage
import com.boxim.feature.profile.data.model.RealNameAuthInfo
import com.boxim.feature.profile.data.model.UserProfile
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import javax.inject.Inject
import javax.inject.Singleton

class ProfileRepository @Inject constructor(
    private val tokenManager: TokenManager,
    private val userApi: UserApi,
    private val realNameAuthApi: RealNameAuthApi,
    private val complaintApi: ComplaintApi,
    private val webSocketManager: WebSocketManager,
    private val appStateManager: AppStateManager
) {
    companion object {
        private const val TAG = "BoxIM"
    }

    fun getCurrentUser(): UserProfile {
        return UserProfile(
            id = tokenManager.userId ?: 0,
            userName = tokenManager.userName ?: "",
            nickName = tokenManager.nickName ?: "",
            headImage = tokenManager.headImage,
            signature = null, // 本地存储不包含签名，需要从服务器获取


            sex = 0, // 本地存储不包含性别，需要从服务器获取


            companyName = null // 本地存储不包含公司名，需要从服务器获取


        )
    }

    fun observeUserInfo(): Flow<UserProfile> {
        return tokenManager.userInfoFlow.map { (userId, userName, nickName, headImage) ->
            UserProfile(
                id = userId ?: 0,
                userName = userName ?: "",
                nickName = nickName ?: "",
                headImage = headImage,
                signature = null, // 本地存储不包含签名，需要从服务器获取


                sex = 0, // 本地存储不包含性别，需要从服务器获取


                companyName = null // 本地存储不包含公司名，需要从服务器获取


            )
        }
    }

suspend fun getUserInfo(): Result<UserProfile> {
        return try {
            val response = userApi.getSelfInfo()
            val userData = response.data
            if (response.isSuccess && userData != null) {
                // 更新本地存储
                tokenManager.saveUserInfo(
                    userId = userData.id,
                    userName = userData.userName ?: "",
                    nickName = userData.nickName,
                    headImage = userData.headImageThumb ?: userData.headImage
                )
                Result.Success(
                    UserProfile(
                        id = userData.id,
                        userName = userData.userName ?: "",
                        nickName = userData.nickName,
                        headImage = userData.headImageThumb ?: userData.headImage,
                        signature = userData.signature,
                        sex = userData.sex ?: 0,
                        companyName = userData.companyName
                    )
                )
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

suspend fun changePassword(oldPassword: String, newPassword: String, confirmPassword: String): Result<Unit> {
        return try {
            val response = userApi.modifyPassword(
                ChangePasswordRequest(
                    oldPassword = oldPassword, 
                    newPassword = newPassword,
                    confirmPassword = confirmPassword
                )
            )
            if (response.isSuccess) {
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    suspend fun logout(clearLocalData: Boolean = false) {
        Log.d(TAG, "[退出登录] 开始退出登录流程, clearLocalData=$clearLocalData")
        
        // 1. 断开 WebSocket
        webSocketManager.disconnect()
        Log.d(TAG, "[退出登录] WebSocket 已断开")
        
        // 2. 清除数据
        appStateManager.logout(clearLocalData)
        Log.d(TAG, "[退出登录] 数据已清除")
        
        // 3. 清除 Token
        // 使用 clearTokens 而不是 clearAll
        tokenManager.clearTokens()
        Log.d(TAG, "[退出登录] Token 已清除（密码凭据已保留）")
    }

suspend fun getRealNameAuthInfo(): RealNameAuthInfo? {
        return try {
            val response = realNameAuthApi.getAuthInfo()
            if (response.isSuccess && response.data != null) {
                val data = response.data!!
                RealNameAuthInfo(
                    authStatus = data.authStatus,
                    realName = data.realName,
                    idCardNumber = data.idCardNumber,
                    idCardFront = data.idCardFront,
                    idCardBack = data.idCardBack,
                    authTime = data.authTime,
                    auditTime = data.auditTime,
                    failReason = data.failReason
                )
            } else {
                // 返回默认未认证状态
                RealNameAuthInfo(
                    authStatus = 0,
                    realName = null,
                    idCardNumber = null,
                    idCardFront = null,
                    idCardBack = null,
                    authTime = null,
                    auditTime = null,
                    failReason = null
                )
            }
        } catch (e: Exception) {
            // 返回默认未认证状态
            RealNameAuthInfo(
                authStatus = 0,
                realName = null,
                idCardNumber = null,
                idCardFront = null,
                idCardBack = null,
                authTime = null,
                auditTime = null,
                failReason = null
            )
        }
    }

suspend fun submitRealNameAuth(
        realName: String,
        idCardNumber: String,
        idCardFront: String,
        idCardBack: String
    ): Result<Unit> {
        return try {
            val response = realNameAuthApi.submitAuth(
                RealNameAuthRequest(
                    realName = realName,
                    idCardNumber = idCardNumber,
                    idCardFront = idCardFront,
                    idCardBack = idCardBack
                )
            )
            if (response.isSuccess) {
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message ?: "提交失败"))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    suspend fun submitComplaint(
        targetType: Int,
        targetId: Long,
        targetName: String,
        type: Int,
        content: String,
        images: List<Map<String, String>>
    ): Result<Unit> {
        return try {
            Log.d(TAG, "[投诉] 提交投诉: targetType=$targetType, targetId=$targetId, targetName=$targetName, type=$type")
            
            // 转换图片列表为 API 需要的格式
            val complaintImages = images.mapNotNull { map ->
                val originalUrl = map["originalUrl"] ?: map["url"]
                val thumbUrl = map["thumbUrl"] ?: originalUrl
                if (originalUrl != null) {
                    ComplaintImage(originalUrl = originalUrl, thumbUrl = thumbUrl ?: originalUrl)
                } else {
                    null
                }
            }
            
            val request = ComplaintRequest(
                targetType = targetType,
                targetId = targetId,
                targetName = targetName,
                type = type,
                content = content,
                images = complaintImages
            )
            
            val response = complaintApi.submitComplaint(request)
            if (response.isSuccess) {
                Log.d(TAG, "[投诉] 提交成功")
                Result.Success(Unit)
            } else {
                Log.e(TAG, "[投诉] 提交失败: ${response.message}")
                Result.Error(Exception(response.message ?: "提交失败"))
            }
        } catch (e: Exception) {
            Log.e(TAG, "[投诉] 提交异常: ${e.message}")
            Result.Error(e)
        }
    }

    suspend fun getComplaintInfo(complaintId: Long): ComplaintInfo? {
        return try {
            Log.d(TAG, "[投诉] 获取投诉详情: id=$complaintId")
            val response = complaintApi.getComplaintDetail(complaintId)
            if (response.isSuccess && response.data != null) {
                val data = response.data!!
                ComplaintInfo(
                    id = data.id,
                    targetType = data.targetType,
                    targetId = data.targetId,
                    targetName = data.targetName,
                    type = data.type,
                    content = data.content,
                    status = data.status,
                    createTime = data.createTime,
                    resolvedTime = data.resolvedTime,
                    resolvedType = data.resolvedType,
                    resolvedSummary = data.resolvedSummary,
                    images = data.images?.map { 
                        ComplaintInfoImage(originalUrl = it.originalUrl, thumbUrl = it.thumbUrl) 
                    } ?: emptyList()
                )
            } else {
                Log.e(TAG, "[投诉] 获取详情失败: ${response.message}")
                null
            }
        } catch (e: Exception) {
            Log.e(TAG, "[投诉] 获取详情异常: ${e.message}")
            null
        }
    }
}

