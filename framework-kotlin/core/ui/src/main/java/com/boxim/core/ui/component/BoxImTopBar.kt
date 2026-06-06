package com.boxim.core.ui.component

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import com.boxim.core.ui.icon.BoxImIcons
import com.boxim.core.ui.theme.BoxImColors
import com.boxim.core.ui.theme.BoxImDimens

fun BoxImTopBar(
    title: String,
    modifier: Modifier = Modifier,
    showBackButton: Boolean = false,
    onBackClick: () -> Unit = {},
    backgroundColor: Color = BoxImColors.Background.surface,
    actions: @Composable RowScope.() -> Unit = {}
) {
    Column(
        modifier = modifier
            .fillMaxWidth()
            .background(backgroundColor)
            .windowInsetsPadding(WindowInsets.statusBars) // 状态栏安全区域


    ) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(BoxImDimens.Toolbar.height)
                .padding(horizontal = BoxImDimens.Toolbar.horizontalPadding)
        ) {
            // 左侧区域 - 返回按钮
            Row(
                modifier = Modifier.align(Alignment.CenterStart),
                verticalAlignment = Alignment.CenterVertically
            ) {
                if (showBackButton) {
                    Box(
                        modifier = Modifier
                            .size(BoxImDimens.Toolbar.iconTouchSize)
                            .clickable(
                                interactionSource = remember { MutableInteractionSource() },
                                indication = null, // 移除波纹效果


                                onClick = onBackClick
                            ),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = BoxImIcons.Navigation.Back,
                            contentDescription = "返回",
                            modifier = Modifier.size(BoxImDimens.Icon.md),
                            tint = BoxImColors.Text.primary
                        )
                    }
                }
            }
            
            // 标题 - 绝对居中
            Text(
                text = title,
                style = androidx.compose.material3.MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.SemiBold,
                color = BoxImColors.Text.primary,
                textAlign = TextAlign.Center,
                modifier = Modifier.align(Alignment.Center)
            )
            
            // 右侧操作按钮
            Row(
                modifier = Modifier.align(Alignment.CenterEnd),
                verticalAlignment = Alignment.CenterVertically
            ) {
                actions()
                Spacer(modifier = Modifier.width(BoxImDimens.Toolbar.horizontalPadding))
            }
        }
    }
}
