package com.boxim.core.ui.component

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.dp
import com.boxim.core.ui.icon.BoxImIcons
import com.boxim.core.ui.theme.BoxImDimens
import com.boxim.core.ui.theme.BoxImColors
import com.boxim.core.ui.util.rememberThrottledAction

fun ArrowMenuItem(
    title: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    icon: ImageVector? = null,
    iconColor: Color = MaterialTheme.colorScheme.primary,
    subtitle: String? = null,
    endContent: @Composable (() -> Unit)? = null
) {
    val safeClick = rememberThrottledAction(key = title, action = onClick)
    Row(
        modifier = modifier
            .fillMaxWidth()
            .clickable(onClick = safeClick)
            .padding(BoxImDimens.Spacing.lg),
        verticalAlignment = Alignment.CenterVertically
    ) {
        // 图标
        if (icon != null) {
            Box(
                modifier = Modifier
                    .size(BoxImDimens.Icon.lg)
                    .clip(RoundedCornerShape(BoxImDimens.Radius.sm))
                    .background(iconColor.copy(alpha = 0.1f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    modifier = Modifier.size(BoxImDimens.Icon.sm),
                    tint = iconColor
                )
            }
            Spacer(modifier = Modifier.width(BoxImDimens.Spacing.md))
        }

        // 标题和副标题
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = title,
                style = MaterialTheme.typography.bodyLarge
            )
            if (subtitle != null) {
                Text(
                    text = subtitle,
                    style = MaterialTheme.typography.bodyMedium,
                    color = BoxImColors.Text.secondary
                )
            }
        }

        // 尾部内容
        if (endContent != null) {
            endContent()
            Spacer(modifier = Modifier.width(BoxImDimens.Spacing.sm))
        }

        // 箭头
        Icon(
            imageVector = BoxImIcons.Navigation.ChevronRight,
            contentDescription = null,
            tint = BoxImColors.Text.hint
        )
    }
}

fun SwitchMenuItem(
    title: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
    modifier: Modifier = Modifier,
    icon: ImageVector? = null,
    iconColor: Color = MaterialTheme.colorScheme.primary,
    subtitle: String? = null,
    enabled: Boolean = true
) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            .clickable(enabled = enabled) { onCheckedChange(!checked) }
            .padding(BoxImDimens.Spacing.lg),
        verticalAlignment = Alignment.CenterVertically
    ) {
        // 图标
        if (icon != null) {
            Box(
                modifier = Modifier
                    .size(BoxImDimens.Icon.lg)
                    .clip(RoundedCornerShape(BoxImDimens.Radius.sm))
                    .background(iconColor.copy(alpha = 0.1f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    modifier = Modifier.size(BoxImDimens.Icon.sm),
                    tint = iconColor
                )
            }
            Spacer(modifier = Modifier.width(BoxImDimens.Spacing.md))
        }

        // 标题和副标题
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = title,
                style = MaterialTheme.typography.bodyLarge
            )
            if (subtitle != null) {
                Text(
                    text = subtitle,
                    style = MaterialTheme.typography.bodySmall,
                    color = BoxImColors.Text.hint
                )
            }
        }

        // 开关
        Switch(
            checked = checked,
            onCheckedChange = onCheckedChange,
            enabled = enabled
        )
    }
}

fun MenuGroup(
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit
) {
    androidx.compose.material3.Card(
        modifier = modifier.fillMaxWidth(),
        colors = androidx.compose.material3.CardDefaults.cardColors(
            containerColor = BoxImColors.Background.white
        ),
        shape = RoundedCornerShape(BoxImDimens.Radius.card)
    ) {
        Column {
            content()
        }
    }
}

fun MenuDivider() {
    HorizontalDivider(
        modifier = Modifier.padding(start = BoxImDimens.Icon.lg + BoxImDimens.Spacing.lg + BoxImDimens.Spacing.md)
    )
}

@Composable
fun DropMenuItem(
    icon: ImageVector,
    text: String,
    onClick: () -> Unit
) {
    val safeClick = rememberThrottledAction(key = text, action = onClick)
    DropdownMenuItem(
        text = {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    modifier = Modifier.size(20.dp)
                )
                Spacer(modifier = Modifier.width(12.dp))
                Text(text)
            }
        },
        onClick = safeClick
    )
}
