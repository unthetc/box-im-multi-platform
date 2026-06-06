package com.boxim.feature.sticker

import com.boxim.core.common.state.AppStateManager
import com.boxim.core.network.api.StickerApi
import com.boxim.core.network.model.sticker.CustomStickerAddRequest
import com.boxim.core.network.model.sticker.CustomStickerResponse
import com.boxim.core.network.model.sticker.StickerAlbumResponse
import com.boxim.core.network.model.sticker.StickerResponse
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class StickerManager @Inject constructor(
    private val stickerApi: StickerApi,
    appStateManager: AppStateManager
) {
    init {
        appStateManager.registerStickersLoader {
            loadAlbums()
        }
    }

    private val _albums = MutableStateFlow<List<StickerAlbumResponse>>(emptyList())
    val albums: StateFlow<List<StickerAlbumResponse>> = _albums.asStateFlow()

    private val stickerCache = mutableMapOf<Long, List<StickerResponse>>()
    private val searchCache = mutableMapOf<String, List<StickerResponse>>()
    private val loadingAlbums = mutableSetOf<Long>()

    private var customStickersCache: List<CustomStickerResponse>? = null

    suspend fun loadAlbums() {
        try {
            val response = stickerApi.getAlbums()
            val data = response.data
            if (response.isSuccess && data != null) {
                _albums.value = data
            }
        } catch (_: Exception) {
            _albums.value = emptyList()
        }
    }

    suspend fun getStickers(albumId: Long): List<StickerResponse> {
        stickerCache[albumId]?.let { return it }
        if (loadingAlbums.contains(albumId)) return emptyList()

        loadingAlbums.add(albumId)
        try {
            val response = stickerApi.getStickers(albumId)
            val data = response.data
            if (response.isSuccess && data != null) {
                stickerCache[albumId] = data
                return data
            }
        } catch (_: Exception) {
            // ignore
        } finally {
            loadingAlbums.remove(albumId)
        }
        return emptyList()
    }

    suspend fun searchStickers(keyword: String): List<StickerResponse> =
        searchStickersResult(keyword).getOrDefault(emptyList())

    suspend fun searchStickersResult(keyword: String): Result<List<StickerResponse>> {
        val name = keyword.trim()
        if (name.isEmpty()) return Result.success(emptyList())
        searchCache[name]?.let { return Result.success(it) }

        return try {
            val response = stickerApi.searchStickers(name)
            val data = response.data
            if (response.isSuccess && data != null) {
                searchCache[name] = data
                Result.success(data)
            } else {
                Result.failure(Exception(response.message ?: "search failed"))
            }
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun getCustomStickers(): List<CustomStickerResponse> {
        customStickersCache?.let { return it }
        return loadCustomStickersFromNetwork()
    }

    private suspend fun loadCustomStickersFromNetwork(): List<CustomStickerResponse> {
        return try {
            val response = stickerApi.getCustomStickers()
            val data: List<CustomStickerResponse> =
                if (response.isSuccess && response.data != null) response.data!! else emptyList()
            customStickersCache = data
            data
        } catch (_: Exception) {
            customStickersCache = emptyList()
            emptyList()
        }
    }

    suspend fun refreshCustomStickers() {
        customStickersCache = null
        loadCustomStickersFromNetwork()
    }

    suspend fun addCustomSticker(request: CustomStickerAddRequest): Boolean {
        return try {
            val response = stickerApi.addCustomSticker(request)
            if (response.isSuccess) {
                customStickersCache = null
                true
            } else {
                false
            }
        } catch (_: Exception) {
            false
        }
    }

    suspend fun deleteCustomSticker(id: Long): Boolean {
        return try {
            val response = stickerApi.deleteCustomSticker(id)
            if (response.isSuccess) {
                customStickersCache = null
                true
            } else {
                false
            }
        } catch (_: Exception) {
            false
        }
    }

    suspend fun topCustomSticker(id: Long): Boolean {
        return try {
            val response = stickerApi.topCustomSticker(id)
            if (response.isSuccess) {
                customStickersCache = null
                true
            } else {
                false
            }
        } catch (_: Exception) {
            false
        }
    }

    fun clear() {
        _albums.value = emptyList()
        stickerCache.clear()
        searchCache.clear()
        customStickersCache = null
    }
}
