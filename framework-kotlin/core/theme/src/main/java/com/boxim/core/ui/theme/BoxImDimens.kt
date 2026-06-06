package com.boxim.core.ui.theme

import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/**
 /**
  /**
   /**
    /**
     /**
      * rpx 转换: 1rpx = 0.5dp
      * 例: 20rpx = 10dp, 30rpx = 15dp, 40rpx = 20dp
      * 使用方式
      * Modifier.padding
      * fontSize = BoxImDimens.TextSize.md
      */
object BoxImDimens {

object Spacing {
        val xxs: Dp = 2.dp // 4rpx


        val none: Dp = 0.dp
        val xs: Dp = 4.dp // 8rpx


        val sm: Dp = 5.dp // 10rpx - 常用小间距


        val md: Dp = 8.dp // 16rpx


        val lg: Dp = 10.dp // 20rpx - 常用


        val xl: Dp = 15.dp // 30rpx - 卡片内边距


        val xxl: Dp = 20.dp // 40rpx


        val xxxl: Dp = 25.dp // 50rpx


    }

object Radius {
        val xs: Dp = 2.dp // 6rpx


        val sm: Dp = 4.dp // 10rpx


        val md: Dp = 5.dp // 12rpx


        val lg: Dp = 7.dp // 16rpx


        val xl: Dp = 9.dp // 20rpx


        val xxl: Dp = 18.dp // 40rpx

        val round: Dp = 48.dp
        val card: Dp = 10.dp // 卡片圆角


    }

object Avatar {
        val xs: Dp = 28.dp // 56rpx

        val sm: Dp = 36.dp // 72rpx


        val md: Dp = 45.dp // 90rpx

        val lg: Dp = 55.dp // 110rpx


        val xl: Dp = 70.dp // 140rpx

        val xxl: Dp = 80.dp // 160rpx - 个人中心头像


    }

object Icon {
        val xxs: Dp = 14.dp // 28rpx


        val xs: Dp = 16.dp // 32rpx


        val sm: Dp = 18.dp // 36rpx


        val md: Dp = 20.dp // 40rpx - 标准


        val lg: Dp = 24.dp // 48rpx


        val xl: Dp = 28.dp // 56rpx


        val xxl: Dp = 32.dp // 64rpx


    }

    object TextSize {
        val mini: TextUnit = 11.sp // 22rpx - 工具栏小字


        val xxs: TextUnit = 10.sp // 20rpx


        val xs: TextUnit = 12.sp // 24rpx = $im-font-size-smaller-extra


        val sm: TextUnit = 13.sp // 26rpx = $im-font-size-smaller


        val md: TextUnit = 14.sp // 28rpx = $im-font-size-small


        val base: TextUnit = 15.sp // 30rpx = $im-font-size

        val lg: TextUnit = 16.sp // 32rpx = $im-font-size-large


        val xl: TextUnit = 17.sp // 34rpx = $im-font-size-larger


        val xxl: TextUnit = 18.sp // 36rpx = $im-font-size-larger-extra



        // 标题 - $im-title-size
        val title: TextUnit = 26.sp // $im-title-size


        val titleMd: TextUnit = 22.sp // $im-title-size-1


        val titleSm: TextUnit = 18.sp // $im-title-size-2


        val titleLg: TextUnit = 28.sp // 大标题


        val titleXl: TextUnit = 32.sp // 特大标题

        val display: TextUnit = 48.sp // 超大展示字体

    }

object ListItem {
        val sm: Dp = 44.dp // 88rpx


        val md: Dp = 50.dp // 100rpx


        val lg: Dp = 56.dp // 112rpx


        val chat: Dp = 68.dp // 136rpx - 聊天列表项


        val friend: Dp = 55.dp // 110rpx - 好友列表项


    }

object Button {
        val heightSm: Dp = 28.dp // 56rpx


        val heightMd: Dp = 36.dp // 72rpx


        val heightLg: Dp = 44.dp // 88rpx


        val minWidth: Dp = 64.dp // 128rpx


    }

object Badge {
        val size: Dp = 16.dp // 32rpx


        val sizeSm: Dp = 8.dp // 16rpx - 红点


        val textSize: TextUnit = 10.sp
    }

object Bubble {
        val paddingH: Dp = 10.dp // 20rpx


        val paddingV: Dp = 6.dp // 12rpx


        val radius: Dp = 9.dp // 20rpx


        val maxWidth: Dp = 220.dp // 440rpx


    }

object Input {
        val height: Dp = 36.dp // 72rpx


        val padding: Dp = 10.dp // 20rpx


        val borderRadius: Dp = 16.dp // 36rpx 圆角输入框


    }

object Switch {
        val trackWidth: Dp = 50.dp
        val trackHeight: Dp = 28.dp
        val thumbSize: Dp = 24.dp
        val thumbPadding: Dp = 2.dp
        val thumbShadow: Dp = 2.dp
    }

object Toolbar {
        val height: Dp = 44.dp // iOS 标准


        val bottomNavHeight: Dp = 50.dp
        val searchBarHeight: Dp = 36.dp // 72rpx


        val horizontalPadding: Dp = 4.dp
        val iconTouchSize: Dp = 40.dp
object Divider {
        val height: Dp = 0.5.dp // 1rpx


        val heightThick: Dp = 1.dp // 2rpx


    }

object Indicator {
        val topMarkWidth: Dp = 3.dp
        val topMarkRadius: Dp = 1.5.dp
        val topDotSize: Dp = 8.dp
    }

object ChatList {
        val rowHeight: Dp = 58.dp
        val swipeActionsWidth: Dp = 186.dp
        val emptyIconSize: Dp = 80.dp
        val emptyEmojiSize: TextUnit = TextSize.title
        val loadingSize: Dp = 24.dp
        val loadingStroke: Dp = 2.dp
    }

object Content {
        val paddingXs: Dp = 5.dp // 10rpx


        val paddingSm: Dp = 8.dp // 16rpx


        val padding: Dp = 10.dp // 20rpx - 常用


        val paddingMd: Dp = 12.dp // 24rpx


        val cardPadding: Dp = 15.dp // 30rpx - 卡片内边距


        val paddingLg: Dp = 24.dp // 48rpx - 表单大间距


        val paddingXl: Dp = 32.dp // 64rpx - 空状态大间距


        val cardMargin: Dp = 10.dp // 20rpx - 卡片间距


        val sectionGap: Dp = 8.dp // 16rpx - 分组间距


    }

object Emoji {
        val large: Dp = 32.dp // 64rpx


        val normal: Dp = 27.dp // 54rpx


        val small: Dp = 18.dp // 36rpx


    }

object Menu {
        val height: Dp = 48.dp // 96rpx - 菜单项高度


        val iconSize: Dp = 22.dp // 44rpx - 菜单图标


        val iconBgSize: Dp = 28.dp // 56rpx - 图标背景


        val paddingH: Dp = 12.dp // 24rpx - 水平内边距


        val paddingV: Dp = 12.dp // 24rpx - 垂直内边距


    }

    object AtUserChip {
        val maxTextWidth: Dp = 72.dp
    }
}
