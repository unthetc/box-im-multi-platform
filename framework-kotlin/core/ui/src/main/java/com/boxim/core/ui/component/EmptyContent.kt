package com.boxim.core.ui.component

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.boxim.core.ui.theme.BoxImColors
import com.boxim.core.ui.theme.BoxImDimens

fun EmptyContent(
    emoji: String,
    title: String,
    subtitle: String,
    modifier: Modifier = Modifier,
    showIcon: Boolean = false,
    buttonText: String? = null,
    onButtonClick: (() -> Unit)? = null
) {
    Box(
        modifier = modifier.fillMaxSize(),
        contentAlignment = Alignment.Center
    ) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            modifier = Modifier.padding(BoxImDimens.Spacing.xxl)
        ) {
            if (showIcon) {
                Box(
                    modifier = Modifier
                        .size(80.dp)
                        .clip(CircleShape)
                        .background(
                            brush = Brush.linearGradient(
                                colors = listOf(
                                    BoxImColors.Background.surfaceVariant,
                                    BoxImColors.Border.default
                                )
                            )
                        ),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = emoji,
                        fontSize = 20.sp
                    )
                }
                Spacer(modifier = Modifier.height(BoxImDimens.Spacing.xl))
            } else {
                Spacer(modifier = Modifier.height(BoxImDimens.Spacing.xs))
            }

            Text(
                text = title,
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Medium,
                color = BoxImColors.Text.primary
            )

            Spacer(modifier = Modifier.height(BoxImDimens.Spacing.sm))

            Text(
                text = subtitle,
                style = MaterialTheme.typography.bodyMedium,
                color = BoxImColors.Text.hint,
                textAlign = TextAlign.Center
            )

            if (buttonText != null && onButtonClick != null) {
                Spacer(modifier = Modifier.height(BoxImDimens.Spacing.xl))
                Button(onClick = onButtonClick) {
                    Text(buttonText)
                }
            }
        }
    }
}

