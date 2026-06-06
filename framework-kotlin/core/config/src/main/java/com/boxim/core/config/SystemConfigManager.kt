package com.boxim.core.config

import com.boxim.core.common.state.AppStateManager
import com.boxim.core.network.api.SystemApi
import com.boxim.core.network.model.system.SystemConfigResponse
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import javax.inject.Inject
import javax.inject.Singleton

class SystemConfigManager @Inject constructor(
    private val systemApi: SystemApi,
    appStateManager: AppStateManager
) {
    init {
        appStateManager.registerConfigLoader {
            loadConfig()
        }
    }

    private val _config = MutableStateFlow<SystemConfigResponse?>(null)
    val config: StateFlow<SystemConfigResponse?> = _config.asStateFlow()

    val isAppInReview: Boolean
        get() = _config.value?.appInReview ?: false

    suspend fun loadConfig() {
        try {
            val response = systemApi.getConfig()
            val data = response.data
            if (response.isSuccess && data != null) {
                _config.value = data
            }
        } catch (_: Exception) {
            _config.value = null
        }
    }

    fun clear() {
        _config.value = null
    }
}
