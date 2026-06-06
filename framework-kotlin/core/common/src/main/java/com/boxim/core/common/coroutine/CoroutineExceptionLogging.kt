package com.boxim.core.common.coroutine

import android.util.Log
import kotlinx.coroutines.CoroutineExceptionHandler

fun loggingCoroutineExceptionHandler(tag: String): CoroutineExceptionHandler =
    CoroutineExceptionHandler { _, throwable ->
        Log.e(tag, "Uncaught coroutine failure", throwable)
    }
