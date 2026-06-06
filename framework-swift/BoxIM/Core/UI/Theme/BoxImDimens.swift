// Core/UI/Theme/BoxImDimens.swift

import SwiftUI

/**
 /**
  /**
   /**
    /**
     /**
      * 1rpx = 0.5pt
      * 例: 20rpx = 10pt, 30rpx = 15pt, 40rpx = 20pt
      * 使用方式
      * .padding
      * .font)
      */
enum BoxImDimens {
    
    /// 间距 - 严格按 rpx 转换
    enum Spacing {
        static let xxs: CGFloat = 2 // 4rpx


        static let xs: CGFloat = 4 // 8rpx


        static let sm: CGFloat = 5 // 10rpx - 常用小间距


        static let md: CGFloat = 8 // 16rpx


        static let lg: CGFloat = 10 // 20rpx - 常用


        static let xl: CGFloat = 15 // 30rpx - 卡片内边距


        static let xxl: CGFloat = 20 // 40rpx


        static let xxxl: CGFloat = 25 // 50rpx


    }
    
    /// 圆角
    enum Radius {
        static let xs: CGFloat = 2 // 6rpx


        static let sm: CGFloat = 4 // 10rpx


        static let md: CGFloat = 5 // 12rpx


        static let lg: CGFloat = 7 // 16rpx


        static let xl: CGFloat = 9 // 20rpx


        static let xxl: CGFloat = 18 // 40rpx

        static let round: CGFloat = 48
        static let card: CGFloat = 10 // 卡片圆角


    }
    
    /// 头像尺寸
    enum Avatar {
        static let xs: CGFloat = 28 // 56rpx

        static let sm: CGFloat = 36 // 72rpx


        static let md: CGFloat = 45 // 90rpx

        static let lg: CGFloat = 55 // 110rpx


        static let xl: CGFloat = 70 // 140rpx

        static let xxl: CGFloat = 80 // 160rpx - 个人中心头像


    }
    
    /// 图标尺寸
    enum Icon {
        static let xxs: CGFloat = 14 // 28rpx


        static let xs: CGFloat = 16 // 32rpx


        static let sm: CGFloat = 18 // 36rpx


        static let md: CGFloat = 20 // 40rpx - 标准


        static let lg: CGFloat = 24 // 48rpx


        static let xl: CGFloat = 28 // 56rpx


        static let xxl: CGFloat = 32 // 64rpx


    }
    
    // - Chat message
    enum ChatMessage {
        static let textCollapsedMaxLines: Int = 6
    }
    
    /// 字体大小
    enum TextSize {
        static let mini: CGFloat = 11 // 22rpx - 工具栏小字


        static let xxs: CGFloat = 10 // 20rpx


        static let xs: CGFloat = 12 // 24rpx


        static let sm: CGFloat = 13 // 26rpx


        static let md: CGFloat = 14 // 28rpx


        static let base: CGFloat = 15 // 30rpx - 基准


        static let lg: CGFloat = 16 // 32rpx


        static let xl: CGFloat = 17 // 34rpx


        static let xxl: CGFloat = 18 // 36rpx


        
        // 标题
        static let title: CGFloat = 26
        static let titleMd: CGFloat = 22
        static let titleSm: CGFloat = 18
        static let titleLg: CGFloat = 28
        static let titleXl: CGFloat = 32
        static let display: CGFloat = 48 // 超大展示字体


    }
    
    /// 列表项高度
    enum ListItem {
        static let sm: CGFloat = 44 // 88rpx


        static let md: CGFloat = 50 // 100rpx


        static let lg: CGFloat = 56 // 112rpx


        static let chat: CGFloat = 68 // 136rpx - 聊天列表项


        static let friend: CGFloat = 55 // 110rpx - 好友列表项


    }
    
    /// 按钮尺寸
    enum Button {
        static let heightSm: CGFloat = 28 // 56rpx


        static let heightMd: CGFloat = 36 // 72rpx


        static let heightLg: CGFloat = 44 // 88rpx


        static let heightXl: CGFloat = 50 // 100rpx


        static let minWidth: CGFloat = 64 // 128rpx


    }
    
    /// 角标
    enum Badge {
        static let size: CGFloat = 16 // 32rpx


        static let sizeSm: CGFloat = 8 // 16rpx - 红点


        static let textSize: CGFloat = 10
    }
    
    /// 消息气泡
    enum Bubble {
        static let paddingH: CGFloat = 10 // 20rpx


        static let paddingV: CGFloat = 6 // 12rpx


        static let radius: CGFloat = 9 // 20rpx


        static let cornerLarge: CGFloat = 12
        static let cornerSmall: CGFloat = 4 // 靠头像一侧小圆角


        static let maxWidth: CGFloat = 220 // 440rpx


    }
    
    /// 输入框
    enum Input {
        static let height: CGFloat = 36 // 72rpx


        static let padding: CGFloat = 10 // 20rpx


        static let borderRadius: CGFloat = 16 // 36rpx 圆角输入框


    }

    /// iOS 风格开关尺寸
    enum Switch {
        static let trackWidth: CGFloat = 50
        static let trackHeight: CGFloat = 28
        static let thumbSize: CGFloat = 24
        static let thumbPadding: CGFloat = 2
        static let thumbShadow: CGFloat = 2
    }
    
    /// 工具栏
    enum Toolbar {
        static let height: CGFloat = 44 // iOS 标准


        static let bottomNavHeight: CGFloat = 50
        static let searchBarHeight: CGFloat = 36 // 72rpx


        static let horizontalPadding: CGFloat = 4
        static let iconTouchSize: CGFloat = 40
    }
    
    /// 分割线
    enum Divider {
        static let height: CGFloat = 0.5 // 1rpx


        static let heightThick: CGFloat = 1 // 2rpx


    }
    
    /// 内容区域
    enum Content {
        static let paddingXs: CGFloat = 5 // 10rpx


        static let paddingSm: CGFloat = 8 // 16rpx


        static let padding: CGFloat = 10 // 20rpx - 常用


        static let paddingMd: CGFloat = 12 // 24rpx


        static let cardPadding: CGFloat = 15 // 30rpx - 卡片内边距


        static let paddingLg: CGFloat = 16 // 页面边距


        static let paddingXl: CGFloat = 24 // 48rpx


        static let paddingXxl: CGFloat = 32 // 64rpx - 空状态大间距


        static let cardMargin: CGFloat = 10 // 20rpx - 卡片间距


        static let sectionGap: CGFloat = 12 // 分组间距


    }
    
    /// Emoji 尺寸
    enum Emoji {
        static let large: CGFloat = 32 // 64rpx


        static let normal: CGFloat = 27 // 54rpx


        static let small: CGFloat = 18 // 36rpx


    }
    
    /// 菜单项
    enum Menu {
        static let height: CGFloat = 48 // 96rpx - 菜单项高度


        static let iconSize: CGFloat = 22 // 44rpx - 菜单图标


        static let iconBgSize: CGFloat = 28 // 56rpx - 图标背景


        static let paddingH: CGFloat = 12 // 24rpx - 水平内边距


        static let paddingV: CGFloat = 14 // 28rpx - 垂直内边距


    }

    enum NavigationBar {
        static let backChevronPointSize: CGFloat = 17
        static let backChevronWeight: Font.Weight = .medium
        /// SwiftUI `ToolbarItem` 返回键相对系统 `UINavigationBar` 指示器的水平微调
        static let customBackLeadingInset: CGFloat = -7
        static var backButtonSymbolFont: Font {
            .system(size: backChevronPointSize, weight: backChevronWeight)
        }
    }

    /// 空状态
    enum EmptyState {
        /// 空状态大图标尺寸
        static let iconSize: CGFloat = 60
    }
    
    /// 输入框上方 @ 成员胶囊：昵称区最大可视宽度；短于此时随内容变窄，超出省略
    enum AtUserChip {
        static let maxTextWidth: CGFloat = 72
    }
}
