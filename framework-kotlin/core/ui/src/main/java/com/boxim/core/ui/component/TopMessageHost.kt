package com.boxim.core.ui.component

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.tween
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.boxim.core.ui.icon.BoxImIcons
import com.boxim.core.ui.theme.BoxImColors
import com.boxim.core.ui.theme.BoxImDimens
import kotlinx.coroutines.delay

enum class MessageType {
    SUCCESS, // 成功


    ERROR, // 错误


    WARNING, // 警告


    INFO // 信息


}

/**
 /**
  /**
   /**
    /**
     /**
      * 统一的消息提示组件，显示在屏幕顶部，自动消失
      * 使用方式
      * ```kotlin
      * // 在 Screen 中
      * TopMessageHost(
      * message = uiState.message
      * onDismiss = viewModel：clearMessage
      * )
      * ```
      * @param message 要显示的消息，null 时隐藏
      * @param messageType 消息类型，决定颜色和图标
      * @param duration 显示时长，默认 2500ms
      * @param onDismiss 消息消失时回调
      */
fun TopMessageHost(
    message: String?,
    messageType: MessageType = MessageType.INFO,
    duration: Long = 2500L,
    onDismiss: () -> Unit
) {
    var visible by remember { mutableStateOf(false) }
    var currentMessage by remember { mutableStateOf<String?>(null) }

    LaunchedEffect(message) {
        if (message != null) {
            currentMessage = message
            visible = true
            delay(duration)
            visible = false
            delay(300) // 等待动画完成


            onDismiss()
        }
    }

    AnimatedVisibility(
        visible = visible && currentMessage != null,
        enter = slideInVertically(
            initialOffsetY = { -it },
            animationSpec = tween(durationMillis = 250)
        ),
        exit = slideOutVertically(
            targetOffsetY = { -it },
            animationSpec = tween(durationMillis = 250)
        )
    ) {
        TopMessageBar(
            message = currentMessage ?: "",
            messageType = messageType
        )
    }
}

private fun TopMessageBar(
    message: String,
    messageType: MessageType
) {
    val (backgroundColor, icon) = when (messageType) {
        MessageType.SUCCESS -> BoxImColors.Status.success to BoxImIcons.Status.Success
        MessageType.ERROR -> BoxImColors.Status.error to BoxImIcons.Status.Error
        MessageType.WARNING -> BoxImColors.Status.warning to BoxImIcons.Status.Warning
        MessageType.INFO -> BoxImColors.Primary.main to BoxImIcons.Settings.Info
    }

    Box(
        modifier = Modifier
            .fillMaxWidth()
            .statusBarsPadding()
            .padding(horizontal = BoxImDimens.Spacing.lg, vertical = BoxImDimens.Spacing.sm)
    ) {
        Surface(
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(BoxImDimens.Radius.lg),
            color = backgroundColor,
            shadowElevation = 4.dp
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = BoxImDimens.Spacing.lg, vertical = BoxImDimens.Spacing.md),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    tint = BoxImColors.Primary.onPrimary,
                    modifier = Modifier.size(BoxImDimens.Icon.sm)
                )
                Spacer(modifier = Modifier.width(BoxImDimens.Spacing.md))
                Text(
                    text = message,
                    color = BoxImColors.Primary.onPrimary,
                    fontSize = BoxImDimens.TextSize.md,
                    modifier = Modifier.weight(1f)
                )
            }
        }
    }
}

/**
 /**
  /**
   /**
    /**
     /**
      * 自动根据消息内容推断类型
      * - 包含"成功"/"完成" -> SUCCESS
      * - 包含"失败"/"错误" -> ERROR
      * - 包含"请"/"警告" -> WARNING
      * - 其他 -> INFO
      */
fun TopMessageHostAuto(
    message: String?,
    duration: Long = 2500L,
    onDismiss: () -> Unit
) {
    val messageType = remember(message) {
        when {
            message == null -> MessageType.INFO
            message.contains("成功") || message.contains("完成") -> MessageType.SUCCESS
            message.contains("失败") || message.contains("错误") -> MessageType.ERROR
            message.contains("请") || message.contains("警告") -> MessageType.WARNING
            else -> MessageType.INFO
        }
    }
    
    TopMessageHost(
        message = message,
        messageType = messageType,
        duration = duration,
        onDismiss = onDismiss
    )
}
