package com.boxim.core.ui.component

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.LineHeightStyle
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.res.stringResource
import com.boxim.core.ui.theme.BoxImColors
import com.boxim.core.ui.R

/**
 /**
  /**
   /**
    /**
     /**
      * 根据数字位数自动调整宽度，避免变形
      * - 1位数: 圆形
      * - 2位数: 胶囊形
      * - 99+: 胶囊形，更宽
      * @param count 未读数量
      * @param isDnd 是否免打扰模式
      * @param size 徽章尺寸，支持 Small、Normal、Large
      * @param modifier Modifier
      */
fun UnreadBadge(
    count: Int,
    isDnd: Boolean = false,
    size: BadgeSize = BadgeSize.Normal,
    modifier: Modifier = Modifier
) {
    if (count <= 0) return

    val backgroundColor = if (isDnd) {
        BoxImColors.Text.secondary
    } else {
        MaterialTheme.colorScheme.error
    }
    
    val displayText = when {
        count > 99 -> stringResource(R.string.badge_99_plus)
        else -> count.toString()
    }
    
    val badgeHeight = size.height
    val fontSize = size.fontSize
    
    // 禁用默认字体 padding，确保文字完全居中
    val textStyle = TextStyle(
        fontSize = fontSize,
        fontWeight = FontWeight.Bold,
        color = BoxImColors.Badge.text,
        platformStyle = PlatformTextStyle(includeFontPadding = false),
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.Both
        )
    )
    
    if (count <= 9) {
        // 1位数：正圆形，固定尺寸
        Box(
            modifier = modifier
                .size(badgeHeight)
                .background(backgroundColor, CircleShape),
            contentAlignment = Alignment.Center
        ) {
            Text(
                text = displayText,
                style = textStyle
            )
        }
    } else {
        // 2位数或99+：胶囊形，固定高度，宽度自适应
        val minWidth = if (count > 99) badgeHeight + 10.dp else badgeHeight + 4.dp
        Box(
            modifier = modifier
                .heightIn(min = badgeHeight)
                .widthIn(min = minWidth)
                .background(backgroundColor, RoundedCornerShape(50))
                .padding(horizontal = 4.dp),
            contentAlignment = Alignment.Center
        ) {
            Text(
                text = displayText,
                style = textStyle
            )
        }
    }
}

enum class BadgeSize(val height: Dp, val fontSize: androidx.compose.ui.unit.TextUnit) {
    Small(16.dp, 9.sp), // 小尺寸，用于紧凑场景


    Normal(18.dp, 10.sp), // 正常尺寸，会话列表等


    Large(20.dp, 11.sp) // 大尺寸，强调场景


}

