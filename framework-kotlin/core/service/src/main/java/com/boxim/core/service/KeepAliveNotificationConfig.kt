package com.boxim.core.service

import android.content.Context
import android.app.PendingIntent

interface KeepAliveNotificationConfig {
    fun getLaunchPendingIntent(context: Context): PendingIntent
    fun getSmallIconResId(): Int
}
