package com.boxim.feature.chat.domain.content

import com.boxim.core.common.util.JsonUtils
import java.util.concurrent.ConcurrentHashMap

object MessageContentDecoder {

    const val MAX_CACHE_SIZE = 4000
    @PublishedApi
    internal val nullMarker = Any()
    @PublishedApi
    internal val parseCache = ConcurrentHashMap<String, Any>()

    @Suppress("UNCHECKED_CAST")
    inline fun <reified T> decode(content: String): T? {
        val key = buildKey<T>(content)
        val cached = parseCache[key]
        if (cached != null) {
            return if (cached === nullMarker) null else cached as? T
        }

        val parsed = JsonUtils.fromJson<T>(content)
        if (parseCache.size >= MAX_CACHE_SIZE) {
            parseCache.clear()
        }
        parseCache[key] = parsed ?: nullMarker
        return parsed
    }

    @PublishedApi
    internal inline fun <reified T> buildKey(content: String): String {
        return "${T::class.java.name}|$content"
    }

    fun clear() {
        parseCache.clear()
    }
}
