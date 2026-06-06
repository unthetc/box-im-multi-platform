package com.boxim.core.common.result

data class Success<T>(val data: T) : Result<T>()

data class Error(
        val exception: Throwable? = null,
        val message: String = exception?.message ?: "未知错误"
    ) : Result<Nothing>()

data object Loading : Result<Nothing>()

val isSuccess: Boolean
        get() = this is Success

val isError: Boolean
        get() = this is Error

val isLoading: Boolean
        get() = this is Loading

    fun getOrNull(): T? = when (this) {
        is Success -> data
        else -> null
    }

    fun getOrDefault(default: @UnsafeVariance T): T = when (this) {
        is Success -> data
        else -> default
    }

    fun errorMessageOrNull(): String? = when (this) {
        is Error -> message
        else -> null
    }

        fun <T> success(data: T): Result<T> = Success(data)

        fun error(message: String): Result<Nothing> = Error(message = message)

        fun error(exception: Throwable): Result<Nothing> = Error(exception = exception)

        fun loading(): Result<Nothing> = Loading
    }
}

suspend fun <T> runCatching(block: suspend () -> T): Result<T> {
    return try {
        Result.Success(block())
    } catch (e: Exception) {
        Result.Error(
            exception = e,
            message = com.boxim.core.common.network.NetworkFailures.humanReadableMessage(e),
        )
    }
}

