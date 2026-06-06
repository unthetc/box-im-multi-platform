package com.boxim.core.ui.component

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil.compose.AsyncImage
import com.boxim.core.ui.icon.BoxImIcons
import com.boxim.core.ui.theme.BoxImColors

enum class AvatarPlaceholderType {
    PERSON,
    GROUP,
    TEXT
}

/**
 /**
  /**
   /**
    /**
     /**
      * @param placeholderLetter 无头像时显示的首字母，非空时优先显示该字母
      * @param showOnline 是否显示在线状态指示器
      * @param online 在线状态
      */
fun Avatar(
    url: String?,
    name: String,
    size: Dp = 48.dp,
    isCircle: Boolean = false,
    placeholderType: AvatarPlaceholderType = AvatarPlaceholderType.TEXT,
    placeholderLetter: String? = null,
    showOnline: Boolean = false,
    online: Boolean = false,
    onClick: (() -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    val shape = if (isCircle) CircleShape else RoundedCornerShape(8.dp)
    val clickModifier = if (onClick != null) {
        modifier.clickable(onClick = onClick)
    } else {
        modifier
    }
    
    // 在线状态指示器大小
    val onlineIndicatorSize = (size.value / 5).coerceAtLeast(8f).dp

    Box(modifier = clickModifier) {
        if (url.isNullOrEmpty()) {
            Box(
                modifier = Modifier
                    .size(size)
                    .clip(shape)
                    .background(MaterialTheme.colorScheme.surfaceVariant),
                contentAlignment = Alignment.Center
            ) {
                val letterToShow = placeholderLetter?.take(1)?.uppercase()
                if (letterToShow != null && letterToShow.isNotEmpty()) {
                    Text(
                        text = letterToShow,
                        color = MaterialTheme.colorScheme.primary,
                        fontSize = (size.value / 2.5).sp
                    )
                } else {
                    when (placeholderType) {
                        AvatarPlaceholderType.PERSON -> {
                            Icon(
                                imageVector = BoxImIcons.User.Person,
                                contentDescription = null,
                                tint = BoxImColors.Text.hint,
                                modifier = Modifier.size(size * 0.45f)
                            )
                        }

                        AvatarPlaceholderType.GROUP -> {
                            Icon(
                                imageVector = BoxImIcons.Group.Group,
                                contentDescription = null,
                                tint = BoxImColors.Text.hint,
                                modifier = Modifier.size(size * 0.45f)
                            )
                        }

                        AvatarPlaceholderType.TEXT -> {
                            // 无 URL、无首字母时用人形图标占位，避免显示「?」；有昵称/头像后照常重组更新
                            val initial = name.firstOrNull()?.toString()?.uppercase()?.takeIf { it.isNotBlank() }
                            if (initial != null) {
                                Text(
                                    text = initial,
                                    color = MaterialTheme.colorScheme.primary,
                                    fontSize = (size.value / 2.5).sp
                                )
                            } else {
                                Icon(
                                    imageVector = BoxImIcons.User.Person,
                                    contentDescription = null,
                                    tint = BoxImColors.Text.hint,
                                    modifier = Modifier.size(size * 0.45f)
                                )
                            }
                        }
                    }
                }
            }
        } else {
            // URL 非空但加载失败时也能显示占位图
            Box(
                modifier = Modifier
                    .size(size)
                    .clip(shape)
                    .background(MaterialTheme.colorScheme.surfaceVariant),
                contentAlignment = Alignment.Center
            ) {
                when (placeholderType) {
                    AvatarPlaceholderType.PERSON -> Icon(
                        imageVector = BoxImIcons.User.Person,
                        contentDescription = null,
                        tint = BoxImColors.Text.hint,
                        modifier = Modifier.size(size * 0.45f)
                    )
                    AvatarPlaceholderType.GROUP -> Icon(
                        imageVector = BoxImIcons.Group.Group,
                        contentDescription = null,
                        tint = BoxImColors.Text.hint,
                        modifier = Modifier.size(size * 0.45f)
                    )
                    AvatarPlaceholderType.TEXT -> {
                        val initial = name.firstOrNull()?.toString()?.uppercase()?.takeIf { it.isNotBlank() }
                        if (initial != null) {
                            Text(
                                text = initial,
                                color = MaterialTheme.colorScheme.primary,
                                fontSize = (size.value / 2.5).sp
                            )
                        } else {
                            Icon(
                                imageVector = BoxImIcons.User.Person,
                                contentDescription = null,
                                tint = BoxImColors.Text.hint,
                                modifier = Modifier.size(size * 0.45f)
                            )
                        }
                    }
                }
                AsyncImage(
                    model = url,
                    contentDescription = name,
                    modifier = Modifier
                        .size(size)
                        .clip(shape),
                    contentScale = ContentScale.Crop
                )
            }
        }
        
        // 在线状态指示器
        if (showOnline) {
            Box(
                modifier = Modifier
                    .size(onlineIndicatorSize)
                    .align(Alignment.BottomEnd)
                    .offset(x = (-1).dp, y = (-1).dp)
                    .clip(CircleShape)
                    .background(if (online) Color(0xFF07C160) else Color(0xFFCCCCCC)) // 绿色在线，灰色离线


                    .border(width = 1.dp, color = Color.White, shape = CircleShape)
            )
        }
    }
}

