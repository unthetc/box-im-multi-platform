package com.boxim.feature.chat.domain.utils

import kotlin.math.round
import org.json.JSONObject

object LocationMessageUtils {

    data class LocationMessageInfo(
        val lat: Double,
        val lon: Double,
        val accuracy: Double? = null,
        val placeName: String? = null,
    )

    fun parseLocationInfo(content: String): LocationMessageInfo? {
        val raw = content.trim()
        if (raw.length < 2 || !raw.startsWith("{")) return null

        val obj = runCatching { JSONObject(raw) }.getOrNull() ?: return null

        // 兼容：既支持顶层 lat/lon，也支持 {"location":{lat,lon}}
        val locationObj = obj.optJSONObject("location")

        fun doubleValue(any: Any?): Double? {
            return when (any) {
                is Number -> any.toDouble()
                is String -> any.toDoubleOrNull()
                else -> null
            }
        }

        val lat = doubleValue(obj.opt("lat") ?: locationObj?.opt("lat")) ?: return null
        val lon = doubleValue(obj.opt("lon") ?: locationObj?.opt("lon")) ?: return null

        if (lat == 0.0 && lon == 0.0) return null

        val accuracy = doubleValue(obj.opt("accuracy") ?: locationObj?.opt("accuracy"))
        val placeName = obj.optString("placeName", null)?.trim()?.takeIf { it.isNotEmpty() }

        return LocationMessageInfo(
            lat = lat,
            lon = lon,
            accuracy = accuracy?.takeIf { it > 0 },
            placeName = placeName,
        )
    }

    fun buildLocationTextContent(
        lat: Double,
        lon: Double,
        accuracy: Double? = null,
        placeName: String? = null,
    ): String {
        val payload = JSONObject().apply {
            put("lat", lat)
            put("lon", lon)
            if (accuracy != null && accuracy > 0) put("accuracy", accuracy)
            if (!placeName.isNullOrBlank()) put("placeName", placeName.trim())
        }

        return payload.toString()
    }

    fun displayLabel(info: LocationMessageInfo): String {
        val pn = info.placeName?.takeIf { it.isNotBlank() }
        if (pn != null) return pn
        // 严格禁止直接展示经纬度：上层 UI 应在定位/反查完成后再展示可读地点名
        return ""
    }

    fun displayDetail(info: LocationMessageInfo): String? {
        val acc = info.accuracy?.takeIf { it > 0 } ?: return null
        return "±${acc.toInt()}m"
    }

    fun displayLabelFromContent(content: String): String {
        val info = parseLocationInfo(content) ?: return ""
        return displayLabel(info)
    }

    // roundedCoord 已废弃：不再用于 UI 展示，避免经纬度泄露/误导用户
}

