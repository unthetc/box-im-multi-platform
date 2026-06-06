package com.boxim.feature.auth.data

import com.boxim.core.common.manager.TokenManager
import com.boxim.core.common.push.GetuiPushLog
import com.boxim.core.common.push.PendingPushCidStore
import com.boxim.core.network.api.UserApi
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import javax.inject.Inject
import javax.inject.Singleton

class PushCidReporter @Inject constructor(
    private val userApi: UserApi,
    private val tokenManager: TokenManager,
    private val pendingPushCidStore: PendingPushCidStore
) {

    suspend fun onClientIdReceived(cid: String) = withContext(Dispatchers.IO) {
        if (cid.isBlank()) return@withContext
        pendingPushCidStore.savePending(cid)
        if (tokenManager.isLoggedIn) {
            reportAndClearOnSuccess(cid)
        }
    }

    suspend fun syncAfterLogin() = withContext(Dispatchers.IO) {
        val cid = pendingPushCidStore.peekPending() ?: return@withContext
        if (!tokenManager.isLoggedIn) return@withContext
        reportAndClearOnSuccess(cid)
    }

    suspend fun removeOnLogout() = withContext(Dispatchers.IO) {
        try {
            userApi.removeCid()
        } catch (_: Exception) {
        }
        pendingPushCidStore.clearPending()
    }

    private suspend fun reportAndClearOnSuccess(cid: String) {
        try {
            val response = userApi.reportCid(cid)
            if (response.isSuccess) {
                pendingPushCidStore.clearPending()
                GetuiPushLog.i("PushCidReporter: reportCid success")
            } else {
                GetuiPushLog.w("PushCidReporter: reportCid failed code=${response.code} msg=${response.message}")
            }
        } catch (e: Exception) {
            GetuiPushLog.w("PushCidReporter: reportCid network error", e)
        }
    }
}
