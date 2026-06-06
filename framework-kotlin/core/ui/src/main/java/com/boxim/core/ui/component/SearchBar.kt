package com.boxim.core.ui.component

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.text.TextStyle
import com.boxim.core.ui.icon.BoxImIcons
import com.boxim.core.ui.theme.BoxImColors
import com.boxim.core.ui.theme.BoxImDimens
import androidx.compose.material3.Text

@Composable
fun BoxImSearchBar(
    value: String,
    onValueChange: (String) -> Unit,
    modifier: Modifier = Modifier,
    placeholder: String = "搜索",
    enabled: Boolean = true,
    prominent: Boolean = false,
    onSearch: (() -> Unit)? = null
) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            .height(BoxImDimens.Toolbar.searchBarHeight)
            .clip(RoundedCornerShape(BoxImDimens.Input.borderRadius))
            .background(if (prominent) BoxImColors.Background.surface else BoxImColors.Background.input)
            .border(
                width = BoxImDimens.Divider.heightThick,
                color = if (prominent) BoxImColors.Border.strong else Color.Transparent,
                shape = RoundedCornerShape(BoxImDimens.Input.borderRadius)
            )
            .padding(horizontal = BoxImDimens.Content.paddingMd),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Icon(
            imageVector = BoxImIcons.Navigation.Search,
            contentDescription = null,
            modifier = Modifier.size(BoxImDimens.Icon.xs),
            tint = BoxImColors.Text.hint
        )
        
        Spacer(modifier = Modifier.width(BoxImDimens.Spacing.md))
        
        BasicTextField(
            value = value,
            onValueChange = onValueChange,
            enabled = enabled,
            singleLine = true,
            cursorBrush = SolidColor(BoxImColors.Primary.main),
            textStyle = TextStyle(
                fontSize = BoxImDimens.TextSize.md,
                color = BoxImColors.Text.primary
            ),
            modifier = Modifier.weight(1f),
            decorationBox = { innerTextField ->
                Box {
                    if (value.isEmpty()) {
                        Text(
                            text = placeholder,
                            fontSize = BoxImDimens.TextSize.md,
                            color = BoxImColors.Text.hint
                        )
                    }
                    innerTextField()
                }
            }
        )
        
        if (value.isNotEmpty()) {
            Icon(
                imageVector = BoxImIcons.Navigation.Close,
                contentDescription = "清除",
                modifier = Modifier
                    .size(BoxImDimens.Icon.xs)
                    .clickable { onValueChange("") },
                tint = BoxImColors.Text.hint
            )
        }
    }
}

