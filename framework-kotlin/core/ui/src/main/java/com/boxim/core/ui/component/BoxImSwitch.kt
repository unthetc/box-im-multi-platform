package com.boxim.core.ui.component

import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import com.boxim.core.ui.theme.BoxImColors
import com.boxim.core.ui.theme.BoxImDimens

/**
 /**
  /**
   /**
    /**
     /**
      * @param checked 是否选中
      * @param onCheckedChange 选中状态改变回调
      * @param enabled 是否可用
      */
fun BoxImSwitch(
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true
) {
    val trackWidth = BoxImDimens.Switch.trackWidth
    val trackHeight = BoxImDimens.Switch.trackHeight
    val thumbSize = BoxImDimens.Switch.thumbSize
    val thumbPadding = BoxImDimens.Switch.thumbPadding
    
    // 滑块位置动画
    val thumbOffset by animateDpAsState(
        targetValue = if (checked) trackWidth - thumbSize - thumbPadding * 2 else 0.dp,
        animationSpec = tween(durationMillis = 200),
        label = "thumbOffset"
    )
    
    // 背景颜色
    val trackColor = if (checked) {
        BoxImColors.Primary.main
    } else {
        // 关闭态需要更高辨识度：使用更稳定的中性灰轨道
        BoxImColors.Border.strong
    }
    
    Box(
        modifier = modifier
            .width(trackWidth)
            .height(trackHeight)
            .clip(RoundedCornerShape(trackHeight / 2))
            .background(if (enabled) trackColor else trackColor.copy(alpha = 0.5f))
            .clickable(
                enabled = enabled,
                interactionSource = remember { MutableInteractionSource() },
                indication = null
            ) {
                onCheckedChange(!checked)
            }
            .padding(thumbPadding),
        contentAlignment = Alignment.CenterStart
    ) {
        // 滑块
        Box(
            modifier = Modifier
                .offset(x = thumbOffset)
                .size(thumbSize)
                .shadow(BoxImDimens.Switch.thumbShadow, CircleShape)
                .clip(CircleShape)
                .background(BoxImColors.Background.surface)
        )
    }
}

