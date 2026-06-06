package com.boxim.core.ui.component

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.boxim.core.ui.theme.BoxImColors
import com.boxim.core.ui.theme.BoxImDimens
import com.boxim.core.ui.theme.clickableNoRipple

@Composable
fun MemberListRow(
    headImage: String?,
    displayName: String,
    modifier: Modifier = Modifier,
    nameColor: Color = BoxImColors.Text.primary,
    showOnline: Boolean = false,
    online: Boolean = false,
    avatarSize: Dp = BoxImDimens.Avatar.md,
    tags: List<Pair<String, Color>> = emptyList(),
    leadingContent: (@Composable () -> Unit)? = null,
    trailingContent: (@Composable () -> Unit)? = null,
    onClick: (() -> Unit)? = null,
    showDivider: Boolean = true
) {
    val rowModifier = Modifier
        .fillMaxWidth()
        .then(
            if (onClick != null) Modifier.clickable(onClick = onClick)
            else Modifier
        )
        .background(BoxImColors.Background.white)
        .padding(horizontal = BoxImDimens.Spacing.md, vertical = BoxImDimens.Spacing.sm)

    Row(
        modifier = modifier.then(rowModifier),
        verticalAlignment = Alignment.CenterVertically
    ) {
        leadingContent?.invoke()
        if (leadingContent != null) {
            Spacer(modifier = Modifier.width(BoxImDimens.Spacing.md))
        }
        Avatar(
            url = headImage,
            name = displayName,
            size = avatarSize,
            isCircle = false,
            showOnline = showOnline,
            online = online
        )
        Spacer(modifier = Modifier.width(BoxImDimens.Spacing.md))
        Row(
            modifier = Modifier.weight(1f),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(BoxImDimens.Spacing.xs)
        ) {
            Text(
                text = displayName,
                modifier = Modifier
                    .weight(1f)
                    .defaultMinSize(minWidth = 0.dp),
                fontSize = BoxImDimens.TextSize.md,
                color = nameColor,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
            tags.forEach { (text, color) ->
                MemberTag(text = text, color = color)
            }
        }
        trailingContent?.invoke()
    }
    if (showDivider) {
        HorizontalDivider(
            color = BoxImColors.Border.divider,
            thickness = BoxImDimens.Divider.heightThick
        )
    }
}

fun MemberGridCell(
    headImage: String?,
    displayName: String,
    online: Boolean = false,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = modifier
            .width(60.dp)
            .clickableNoRipple(onClick = onClick)
    ) {
        Avatar(
            url = headImage,
            name = displayName,
            size = BoxImDimens.Avatar.md,
            isCircle = false,
            showOnline = true,
            online = online
        )
        Spacer(modifier = Modifier.height(BoxImDimens.Spacing.xs))
        Text(
            text = displayName,
            fontSize = BoxImDimens.TextSize.xs,
            color = BoxImColors.Text.secondary,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
            textAlign = TextAlign.Center
        )
    }
}

@Composable
fun MemberTag(text: String, color: Color) {
    Surface(
        color = color.copy(alpha = 0.1f),
        shape = MaterialTheme.shapes.small
    ) {
        Text(
            text = text,
            fontSize = BoxImDimens.TextSize.xs,
            color = color,
            modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
        )
    }
}
