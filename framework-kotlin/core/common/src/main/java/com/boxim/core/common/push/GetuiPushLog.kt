package com.boxim.core.common.push

import android.util.Log

object GetuiPushLog {
    const val TAG = "BoxIM-Getui"

    fun i(message: String) {
        Log.i(TAG, message)
    }

    fun w(message: String, throwable: Throwable? = null) {
        if (throwable != null) Log.w(TAG, message, throwable)
        else Log.w(TAG, message)
    }
}
