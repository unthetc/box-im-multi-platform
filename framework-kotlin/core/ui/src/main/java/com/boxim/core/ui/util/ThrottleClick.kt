package com.boxim.core.ui.util

import android.os.SystemClock
import androidx.compose.foundation.clickable
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier

/** 默认防连点间隔 */
const val BoxImClickThrottleDefaultMs = 600L

/**
 * 防连点 Action
 * @param key 变化时重置节流状态
 * @param windowMs 节流窗口
 */
@Composable
fun rememberThrottledAction(
    key: Any? = null,
    windowMs: Long = BoxImClickThrottleDefaultMs,
    action: () -> Unit
): () -> Unit {
    val latest by rememberUpdatedState(action)
    var lastTriggeredUptime by remember(key) { mutableLongStateOf(0L) }
    return remember(key, windowMs) {
        {
            val now = SystemClock.uptimeMillis()
            if (now - lastTriggeredUptime >= windowMs) {
                lastTriggeredUptime = now
                latest()
            }
        }
    }
}

/** 带防连点的 clickable */
@Composable
fun Modifier.clickableThrottled(
    key: Any? = null,
    windowMs: Long = BoxImClickThrottleDefaultMs,
    enabled: Boolean = true,
    onClick: () -> Unit
): Modifier {
    val throttled = rememberThrottledAction(key, windowMs, onClick)
    return this.clickable(enabled = enabled, onClick = throttled)
}
