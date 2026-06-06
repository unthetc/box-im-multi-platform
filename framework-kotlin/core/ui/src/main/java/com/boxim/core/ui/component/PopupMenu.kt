package com.boxim.core.ui.component

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.activity.compose.BackHandler
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import com.boxim.core.ui.util.rememberThrottledAction
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInWindow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.boxim.core.ui.theme.BoxImColors
import com.boxim.core.ui.theme.BoxImDimens

private data class PopupMenuLayoutResult(
    val offsetX: Int,
    val offsetY: Int,
    val triangleLeftInBarPx: Float,
    val showBelowMenu: Boolean
)

data class PopupMenuItem(
    val key: String,
    val name: String,
    val icon: ImageVector? = null,
    val danger: Boolean = false
)

/**
 /**
  /**
   /**
    /**
     /**
      * @param anchorCenterX 锚点水平中心，窗口坐标
      * @param anchorTopY 锚点顶部 Y，窗口坐标，菜单在上方时紧贴此值
      * @param anchorBottomY 锚点底部 Y，窗口坐标，菜单在下方时紧贴此值
      */
fun PopupMenu(
    items: List<PopupMenuItem>,
    anchorCenterX: Float,
    anchorTopY: Float,
    anchorBottomY: Float,
    onDismiss: () -> Unit,
    onItemClick: (PopupMenuItem) -> Unit,
    modifier: Modifier = Modifier
) {
    val density = LocalDensity.current

    val marginHorizontal = 36.dp
    val maxMenuWidth = 280.dp
    val menuRowInnerHeight = 48.dp
    val rowDividerThickness = 1.dp
    val pointerWidth = 14.dp
    val pointerHeight = 8.dp
    val marginVertical = 8.dp
    val menuBarColor = Color(0xFF111111)

    BackHandler(onBack = onDismiss)
    Box(modifier = Modifier.fillMaxSize().then(modifier)) {
        var overlayOrigin by remember { mutableStateOf(Offset.Zero) }
        BoxWithConstraints(
            modifier = Modifier
                .fillMaxSize()
                .onGloballyPositioned { coords ->
                    if (!coords.isAttached) return@onGloballyPositioned
                    val p = coords.positionInWindow()
                    overlayOrigin = Offset(p.x, p.y)
                }
        ) {
            val containerWidthDp = maxWidth
            val containerHeightDp = maxHeight
            // 从上至下多行；每行从左至右，每行最多 5 项
            // 单格宽度按「满 5 列时的条宽」换算；实际条宽 = 内边距 + 格宽 ×最大列数，仅 3 个时只占约 3 列宽
            val itemRows = remember(items) { items.chunked(5) }
            val rowCount = remember(itemRows) {
                if (itemRows.isEmpty()) 1 else itemRows.size
            }
            val barMaxWidth =
                minOf(maxMenuWidth, containerWidthDp - marginHorizontal * 2).coerceAtLeast(0.dp)
            val menuInnerHorizontalPad = 8.dp * 2
            val cellWidth = (barMaxWidth - menuInnerHorizontalPad) / 5
            val maxItemsInAnyRow = remember(itemRows) {
                if (itemRows.isEmpty()) 1 else itemRows.maxOf { it.size }
            }
            val menuWidth =
                (menuInnerHorizontalPad + cellWidth * maxItemsInAnyRow).coerceAtMost(barMaxWidth)
            val menuVerticalPadding = 12.dp
            val menuSurfaceHeight = remember(rowCount) {
                menuVerticalPadding +
                    menuRowInnerHeight * rowCount +
                    rowDividerThickness * maxOf(0, rowCount - 1)
            }
            val layout = with(density) {
                val containerWidthPx = containerWidthDp.toPx()
                val containerHeightPx = containerHeightDp.toPx()
                val windowBottomY = overlayOrigin.y + containerHeightPx
                val menuWidthPx = menuWidth.toPx()
                val menuSurfaceHeightPx = menuSurfaceHeight.toPx()
                val pointerWidthPx = pointerWidth.toPx()
                val pointerHeightPx = pointerHeight.toPx()
                val totalBlockHeightPx = menuSurfaceHeightPx + pointerHeightPx
                val marginHPx = marginHorizontal.toPx()
                val marginVPx = marginVertical.toPx()
                val gapPx = 8.dp.toPx()

                val statusTopPx = WindowInsets.statusBars.getTop(this)
                val navBottomPx = WindowInsets.navigationBars.getBottom(this)
                val toolbarPx = 56.dp.toPx()
                val inputReservePx = 56.dp.toPx()
                val headerBottomPx = statusTopPx + toolbarPx
                val bottomSafePx = navBottomPx + inputReservePx
                val minY = headerBottomPx
                val maxYWindow =
                    (windowBottomY - totalBlockHeightPx - bottomSafePx).coerceAtLeast(minY)

                val idealAboveY = anchorTopY - totalBlockHeightPx - gapPx
                val idealBelowY = anchorBottomY + gapPx

                // 全程使用窗口 Y；idealBelow 底部须落在输入区之上
                val fitsBelowFull =
                    idealBelowY + totalBlockHeightPx <= windowBottomY - bottomSafePx - marginVPx * 0.5f
                val fitsAboveIdeal = idealAboveY >= minY + marginVPx * 0.5f

                var showBelow = when {
                    fitsAboveIdeal -> false
                    fitsBelowFull -> true
                    else -> {
                        val spaceAbove = (anchorTopY - headerBottomPx).coerceAtLeast(0f)
                        val spaceBelow =
                            (windowBottomY - bottomSafePx - anchorBottomY).coerceAtLeast(0f)
                        spaceBelow > spaceAbove
                    }
                }

                if (!showBelow && idealAboveY < minY && fitsBelowFull) {
                    showBelow = true
                }
                if (showBelow && idealBelowY > maxYWindow && fitsAboveIdeal) {
                    showBelow = false
                }

                var yWindow = if (showBelow) idealBelowY else idealAboveY
                yWindow = yWindow.coerceIn(minY, maxYWindow)

                // coerce 后仍可能压住锚点：再纠正一次
                val menuBottom = yWindow + totalBlockHeightPx
                val menuTop = yWindow
                if (!showBelow && menuBottom > anchorTopY - gapPx) {
                    if (fitsBelowFull) {
                        showBelow = true
                        yWindow = idealBelowY.coerceIn(minY, maxYWindow)
                    }
                } else if (showBelow && menuTop < anchorBottomY + gapPx - 1f) {
                    if (fitsAboveIdeal && idealAboveY >= minY) {
                        showBelow = false
                        yWindow = idealAboveY.coerceIn(minY, maxYWindow)
                    }
                }

                val clampedYWindow = yWindow

                val rawX = anchorCenterX - menuWidthPx / 2f
                val clampedXWindow = rawX
                    .coerceAtLeast(overlayOrigin.x + marginHPx)
                    .coerceAtMost(overlayOrigin.x + containerWidthPx - menuWidthPx - marginHPx)

                val triangleCenterInMenu = anchorCenterX - clampedXWindow
                val triangleLeftUnclamped = triangleCenterInMenu - pointerWidthPx / 2f
                val triangleLeftInBar =
                    triangleLeftUnclamped.coerceIn(0f, (menuWidthPx - pointerWidthPx).coerceAtLeast(0f))

                PopupMenuLayoutResult(
                    offsetX = (clampedXWindow - overlayOrigin.x).toInt(),
                    offsetY = (clampedYWindow - overlayOrigin.y).toInt(),
                    triangleLeftInBarPx = triangleLeftInBar,
                    showBelowMenu = showBelow
                )
            }
            val offsetX = layout.offsetX
            val offsetY = layout.offsetY
            val triangleLeftInBarPx = layout.triangleLeftInBarPx
            val showBelowMenu = layout.showBelowMenu

            Box(modifier = Modifier.fillMaxSize()) {
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .clickable(
                            interactionSource = remember { MutableInteractionSource() },
                            indication = null,
                            onClick = { onDismiss() }
                        )
                ) {}

                Column(
                    modifier = Modifier
                        .offset { IntOffset(offsetX, offsetY) }
                        .width(menuWidth)
                ) {
                    if (showBelowMenu) {
                        MenuBubblePointerCanvas(
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(pointerHeight),
                            pointerLeftPx = triangleLeftInBarPx,
                            pointerWidthPx = with(density) { pointerWidth.toPx() },
                            pointerHeightPx = with(density) { pointerHeight.toPx() },
                            pointsUp = true,
                            fillColor = menuBarColor
                        )
                    }
                    Surface(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(menuSurfaceHeight),
                        shape = RoundedCornerShape(BoxImDimens.Radius.lg),
                        color = menuBarColor,
                        shadowElevation = 8.dp
                    ) {
                        Column(
                            modifier = Modifier.padding(horizontal = 8.dp, vertical = 6.dp)
                        ) {
                            itemRows.forEachIndexed { rowIndex, rowItems ->
                                if (rowIndex > 0) {
                                    HorizontalDivider(
                                        thickness = rowDividerThickness,
                                        color = Color.White.copy(alpha = 0.14f)
                                    )
                                }
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .height(menuRowInnerHeight),
                                    horizontalArrangement = Arrangement.Start,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    rowItems.forEach { item ->
                                        PopupMenuItemRow(
                                            modifier = Modifier.width(cellWidth),
                                            item = item,
                                            onClick = {
                                                onItemClick(item)
                                                onDismiss()
                                            }
                                        )
                                    }
                                }
                            }
                        }
                    }
                    if (!showBelowMenu) {
                        MenuBubblePointerCanvas(
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(pointerHeight),
                            pointerLeftPx = triangleLeftInBarPx,
                            pointerWidthPx = with(density) { pointerWidth.toPx() },
                            pointerHeightPx = with(density) { pointerHeight.toPx() },
                            pointsUp = false,
                            fillColor = menuBarColor
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun MenuBubblePointerCanvas(
    modifier: Modifier,
    pointerLeftPx: Float,
    pointerWidthPx: Float,
    pointerHeightPx: Float,
    pointsUp: Boolean,
    fillColor: Color
) {
    Canvas(modifier = modifier) {
        val path = Path().apply {
            if (pointsUp) {
                moveTo(pointerLeftPx, pointerHeightPx)
                lineTo(pointerLeftPx + pointerWidthPx / 2f, 0f)
                lineTo(pointerLeftPx + pointerWidthPx, pointerHeightPx)
            } else {
                moveTo(pointerLeftPx, 0f)
                lineTo(pointerLeftPx + pointerWidthPx / 2f, pointerHeightPx)
                lineTo(pointerLeftPx + pointerWidthPx, 0f)
            }
            close()
        }
        drawPath(path, fillColor)
    }
}

@Composable
private fun PopupMenuItemRow(
    item: PopupMenuItem,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    val textColor = if (item.danger) BoxImColors.Status.danger else Color.White
    val safeClick = rememberThrottledAction(key = item.key, action = onClick)

    Column(
        modifier = modifier
            .padding(horizontal = 2.dp)
            .clickable(onClick = safeClick),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        if (item.icon != null) {
            Icon(
                imageVector = item.icon,
                contentDescription = item.name,
                tint = textColor,
                modifier = Modifier.size(14.dp)
            )
        }
        Text(
            text = item.name,
            color = textColor,
            fontSize = 10.sp,
            lineHeight = 12.sp,
            maxLines = 2,
            overflow = TextOverflow.Ellipsis,
            textAlign = TextAlign.Center
        )
    }
}
