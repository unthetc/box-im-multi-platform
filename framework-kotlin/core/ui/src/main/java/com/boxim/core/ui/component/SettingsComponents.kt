package com.boxim.core.ui.component

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import com.boxim.core.ui.icon.BoxImIcons
import com.boxim.core.ui.theme.BoxImColors
import com.boxim.core.ui.theme.BoxImDimens

fun SettingsGroup(
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit
) {
    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(vertical = BoxImDimens.Spacing.sm)
            .clip(RoundedCornerShape(BoxImDimens.Radius.card))
            .background(BoxImColors.Background.surface)
    ) {
        content()
    }
}

fun ArrowSettingsItem(
    title: String,
    modifier: Modifier = Modifier,
    icon: ImageVector? = null,
    iconTint: Color = BoxImColors.Primary.main,
    content: String? = null,
    onClick: () -> Unit = {}
) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            .height(BoxImDimens.ListItem.md)
            .clickable(onClick = onClick)
            .padding(horizontal = BoxImDimens.Spacing.md),
        verticalAlignment = Alignment.CenterVertically
    ) {
        icon?.let {
            Icon(
                imageVector = it,
                contentDescription = null,
                tint = iconTint,
                modifier = Modifier.size(BoxImDimens.Icon.md)
            )
            Spacer(modifier = Modifier.width(BoxImDimens.Spacing.md))
        }
        
        Text(
            text = title,
            style = MaterialTheme.typography.bodyMedium,
            color = BoxImColors.Text.primary,
            modifier = Modifier.weight(1f)
        )
        
        content?.let {
            Text(
                text = it,
                style = MaterialTheme.typography.bodySmall,
                color = BoxImColors.Text.secondary
            )
            Spacer(modifier = Modifier.width(BoxImDimens.Spacing.xs))
        }
        
        Icon(
            imageVector = BoxImIcons.Navigation.ChevronRight,
            contentDescription = null,
            tint = BoxImColors.Text.hint,
            modifier = Modifier.size(BoxImDimens.Icon.md)
        )
    }
}

fun SwitchSettingsItem(
    title: String,
    checked: Boolean,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    onCheckedChange: (Boolean) -> Unit = {}
) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            .height(BoxImDimens.ListItem.md)
            .padding(horizontal = BoxImDimens.Spacing.md),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(
            text = title,
            style = MaterialTheme.typography.bodyMedium,
            color = BoxImColors.Text.primary,
            modifier = Modifier.weight(1f)
        )
        
        Switch(
            checked = checked,
            onCheckedChange = onCheckedChange,
            enabled = enabled,
            colors = SwitchDefaults.colors(
                checkedThumbColor = BoxImColors.Background.surface,
                checkedTrackColor = BoxImColors.Primary.main,
                uncheckedThumbColor = BoxImColors.Background.surface,
                uncheckedTrackColor = BoxImColors.Fill.secondary
            )
        )
    }
}

fun ButtonSettingsItem(
    title: String,
    modifier: Modifier = Modifier,
    icon: ImageVector? = null,
    type: ButtonType = ButtonType.Normal,
    onClick: () -> Unit = {}
) {
    val textColor = when (type) {
        ButtonType.Normal -> BoxImColors.Text.primary
        ButtonType.Primary -> BoxImColors.Primary.main
        ButtonType.Danger -> BoxImColors.Status.error
    }
    
    Row(
        modifier = modifier
            .fillMaxWidth()
            .height(BoxImDimens.ListItem.md)
            .clickable(onClick = onClick)
            .padding(horizontal = BoxImDimens.Spacing.md),
        horizontalArrangement = Arrangement.Center,
        verticalAlignment = Alignment.CenterVertically
    ) {
        icon?.let {
            Icon(
                imageVector = it,
                contentDescription = null,
                tint = textColor,
                modifier = Modifier.size(BoxImDimens.Icon.md)
            )
            Spacer(modifier = Modifier.width(BoxImDimens.Spacing.xs))
        }
        
        Text(
            text = title,
            style = MaterialTheme.typography.bodyMedium,
            color = textColor,
            fontWeight = FontWeight.SemiBold
        )
    }
}

enum class ButtonType {
    Normal,
    Primary,
    Danger
}

fun SettingsDivider(
    modifier: Modifier = Modifier
) {
    Spacer(
        modifier = modifier
            .fillMaxWidth()
            .height(BoxImDimens.Divider.height)
            .background(BoxImColors.Border.divider)
    )
}
