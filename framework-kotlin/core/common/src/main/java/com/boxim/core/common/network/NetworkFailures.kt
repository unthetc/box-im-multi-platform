package com.boxim.core.common.network

import java.io.IOException
import java.net.ConnectException
import java.net.SocketTimeoutException
import java.net.UnknownHostException

object NetworkFailures {
    fun isNetworkFailure(throwable: Throwable?): Boolean {
        var current = throwable
        while (current != null) {
            when (current) {
                is ConnectException,
                is SocketTimeoutException,
                is UnknownHostException,
                is IOException -> return true
            }
            current = current.cause
        }
        return false
    }

    fun humanReadableMessage(
        throwable: Throwable?,
        networkMessage: String = "网络异常，请检查网络或服务器地址",
        fallback: String = "操作失败，请稍后重试",
    ): String {
        if (isNetworkFailure(throwable)) return networkMessage
        val raw = throwable?.message?.trim()
        return if (!raw.isNullOrEmpty()) raw else fallback
    }
}
