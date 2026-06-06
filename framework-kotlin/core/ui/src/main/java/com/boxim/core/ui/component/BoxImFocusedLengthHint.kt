package com.boxim.core.ui.component

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import com.boxim.core.ui.theme.BoxImColors
import com.boxim.core.ui.theme.BoxImDimens

fun BoxImFocusedLengthHintLine(
    visible: Boolean,
    ruleText: String,
    currentLength: Int,
    maxLength: Int,
    modifier: Modifier = Modifier,
    textAlign: TextAlign = TextAlign.Start,
) {
    AnimatedVisibility(
        visible = visible,
        enter = fadeIn() + expandVertically(expandFrom = Alignment.Top),
        exit = fadeOut() + shrinkVertically(shrinkTowards = Alignment.Top),
    ) {
        Text(
            text = "$ruleText · $currentLength/$maxLength",
            modifier = modifier.fillMaxWidth(),
            fontSize = BoxImDimens.TextSize.xs,
            color = BoxImColors.Text.hint,
            textAlign = textAlign,
        )
    }
}

fun BoxImOutlinedLengthSupportingText(
    focused: Boolean,
    ruleText: String,
    currentLength: Int,
    maxLength: Int,
    errorText: String? = null,
) {
    Column(modifier = Modifier.fillMaxWidth()) {
        if (errorText != null) {
            Text(
                text = errorText,
                color = BoxImColors.Status.error,
                fontSize = BoxImDimens.TextSize.xs,
            )
        }
        BoxImFocusedLengthHintLine(
            visible = focused,
            ruleText = ruleText,
            currentLength = currentLength,
            maxLength = maxLength,
        )
    }
}
