package com.boxim.core.ui.component

import androidx.compose.material3.Text
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.delay

fun LoadingDotsText(
    baseText: String,
    modifier: Modifier = Modifier,
    color: Color = Color.Unspecified,
    style: TextStyle = TextStyle.Default,
    intervalMs: Long = 450L,
    dotsAreaWidth: Dp = 16.dp
) {
    var dotCount by remember { mutableStateOf(0) }

    LaunchedEffect(baseText, intervalMs) {
        while (true) {
            dotCount = (dotCount + 1) % 4
            delay(intervalMs)
        }
    }

    Row(modifier = modifier, verticalAlignment = Alignment.CenterVertically) {
        Text(
            text = baseText,
            color = color,
            style = style
        )
        // 固定点位宽度，避免随着 "." ".." "..." 导致主文案左右抖动
        Box(
            modifier = Modifier.width(dotsAreaWidth),
            contentAlignment = Alignment.CenterStart
        ) {
            Text(
                text = ".".repeat(dotCount),
                color = color,
                style = style
            )
        }
    }
}
