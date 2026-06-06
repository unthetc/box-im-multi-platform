package com.boxim.core.network.model

import com.squareup.moshi.Json

data class ApiResponse<T>(
    @Json(name = "code")
    val code: Int,

    @Json(name = "message")
    val message: String? = null,

    @Json(name = "data")
    val data: T? = null
) {
val isSuccess: Boolean
        get() = code == 200
}

