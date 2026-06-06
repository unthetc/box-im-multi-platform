package com.boxim.core.common.util

import com.squareup.moshi.Moshi
import com.squareup.moshi.kotlin.reflect.KotlinJsonAdapterFactory

object JsonUtils {
    
val moshi: Moshi by lazy {
        Moshi.Builder()
            .addLast(KotlinJsonAdapterFactory())
            .build()
    }
    
     /** 解析 JSON 字符串为指定类型
    inline fun <reified T> fromJson(json: String): T? {
        return try {
            moshi.adapter(T::class.java).fromJson(json)
        } catch (e: Exception) {
            null
        }
    }
    
     /** 将对象序列化为 JSON 字符串
    inline fun <reified T> toJson(obj: T): String {
        return moshi.adapter(T::class.java).toJson(obj)
    }
}
