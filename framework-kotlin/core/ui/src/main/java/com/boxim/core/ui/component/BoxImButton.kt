package com.boxim.core.ui.component

import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.BorderStroke
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import com.boxim.core.ui.theme.BoxImColors
import com.boxim.core.ui.theme.BoxImDimens

enum class BoxImButtonVariant {
    Primary,
    Secondary,
    Tertiary,
    Destructive
}

enum class BoxImButtonSize {
    Sm,
    Md,
    Lg
}

@Composable
fun BoxImButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    loading: Boolean = false,
    variant: BoxImButtonVariant = BoxImButtonVariant.Primary,
    size: BoxImButtonSize = BoxImButtonSize.Lg
) {
    val height = when (size) {
        BoxImButtonSize.Sm -> BoxImDimens.Button.heightSm
        BoxImButtonSize.Md -> BoxImDimens.Button.heightMd
        BoxImButtonSize.Lg -> BoxImDimens.Button.heightLg
    }

    val contentPadding = PaddingValues(horizontal = BoxImDimens.Content.paddingLg)

    val (containerColor, contentColor, borderColor) = when (variant) {
        BoxImButtonVariant.Primary -> Triple(BoxImColors.Primary.main, BoxImColors.Primary.onPrimary, null)
        BoxImButtonVariant.Secondary -> Triple(BoxImColors.Fill.secondary, BoxImColors.Primary.main, BoxImColors.Border.divider)
        BoxImButtonVariant.Tertiary -> Triple(Color.Transparent, BoxImColors.Primary.main, null)
        BoxImButtonVariant.Destructive -> Triple(BoxImColors.Status.danger, BoxImColors.Primary.onPrimary, null)
    }

    val effectiveEnabled = enabled && !loading

    when (variant) {
        BoxImButtonVariant.Tertiary -> {
            TextButton(
                onClick = onClick,
                enabled = effectiveEnabled,
                modifier = modifier
                    .defaultMinSize(minHeight = height)
                    .padding(vertical = BoxImDimens.Spacing.xs),
                colors = ButtonDefaults.textButtonColors(
                    contentColor = contentColor,
                    disabledContentColor = BoxImColors.Text.disabled
                )
            ) {
                ButtonContent(text = text, loading = loading, contentColor = contentColor)
            }
        }
        BoxImButtonVariant.Secondary -> {
            OutlinedButton(
                onClick = onClick,
                enabled = effectiveEnabled,
                modifier = modifier
                    .height(height)
                    .defaultMinSize(minHeight = height),
                contentPadding = contentPadding,
                colors = ButtonDefaults.outlinedButtonColors(
                    containerColor = containerColor,
                    contentColor = contentColor,
                    disabledContainerColor = containerColor,
                    disabledContentColor = BoxImColors.Text.disabled
                ),
                border = BorderStroke(
                    width = BoxImDimens.Divider.heightThick,
                    color = borderColor ?: BoxImColors.Border.divider
                ),
                shape = androidx.compose.foundation.shape.RoundedCornerShape(BoxImDimens.Radius.xxl)
            ) {
                ButtonContent(text = text, loading = loading, contentColor = contentColor)
            }
        }
        else -> {
            Button(
                onClick = onClick,
                enabled = effectiveEnabled,
                modifier = modifier.height(height),
                contentPadding = contentPadding,
                colors = ButtonDefaults.buttonColors(
                    containerColor = containerColor,
                    contentColor = contentColor,
                    disabledContainerColor = containerColor.copy(alpha = 0.5f),
                    disabledContentColor = BoxImColors.Text.disabled
                ),
                shape = androidx.compose.foundation.shape.RoundedCornerShape(BoxImDimens.Radius.xxl)
            ) {
                ButtonContent(text = text, loading = loading, contentColor = contentColor)
            }
        }
    }
}

@Composable
private fun ButtonContent(
    text: String,
    loading: Boolean,
    contentColor: Color
) {
    if (loading) {
        CircularProgressIndicator(
            color = contentColor,
            strokeWidth = BoxImDimens.Divider.heightThick
        )
    } else {
        Text(
            text = text,
            style = MaterialTheme.typography.labelLarge,
            fontWeight = FontWeight.SemiBold
        )
    }
}

