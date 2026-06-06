package com.boxim.core.ui.component

import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Snackbar
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.boxim.core.ui.theme.BoxImColors
import com.boxim.core.ui.theme.BoxImDimens

/**
 /**
  /**
   /**
    /**
     /**
      * 统一的顶部消息提示组件，用于替代默认底部 Snackbar
      * 显示在 TopAppBar 下方
      * 使用方式
      * ```kotlin
      * Box) {
      * Scaffold { ... }
      * TopSnackbarHost(
      * hostState = snackbarHostState
      * modifier = Modifier.align
      * )
      * }
      * ```
      * @param hostState Snackbar 状态
      * @param modifier 修饰符
      * @param topBarHeight TopAppBar 高度，默认 64.dp
      */
fun TopSnackbarHost(
    hostState: SnackbarHostState,
    modifier: Modifier = Modifier,
    topBarHeight: Dp = 64.dp
) {
    SnackbarHost(
        hostState = hostState,
        modifier = modifier
            .statusBarsPadding()
            .padding(top = topBarHeight + BoxImDimens.Spacing.md)
            .padding(horizontal = BoxImDimens.Spacing.lg),
        snackbar = { data ->
            Snackbar(
                snackbarData = data,
                shape = RoundedCornerShape(BoxImDimens.Radius.lg),
                containerColor = BoxImColors.Primary.main,
                contentColor = BoxImColors.Primary.onPrimary
            )
        }
    )
}
