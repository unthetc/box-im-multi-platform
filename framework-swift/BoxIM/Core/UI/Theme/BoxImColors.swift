// Core/UI/Theme/BoxImColors.swift

import SwiftUI

/**
 /**
  /**
   /**
    /**
     /**
      * 使用方式
      * .foregroundColor
      * .background
      */
enum BoxImColors {
    
    /// 主题色 - $im-color-primary: #3e45d7
    enum Primary {
        static let main = Color(hex: 0x3E45D7) // 主色


        static let light1 = Color(hex: 0x5158DB) // 10% 混白


        static let light2 = Color(hex: 0x656ADF) // 20% 混白


        static let light3 = Color(hex: 0x787DE3) // 30% 混白


        static let light4 = Color(hex: 0x8B8FE7) // 40% 混白


        static let light5 = Color(hex: 0x9FA2EB) // 50% 混白


        static let light6 = Color(hex: 0xB2B4EF) // 60% 混白


        static let light7 = Color(hex: 0xC5C7F3) // 70% 混白


        static let light8 = Color(hex: 0xD8DAF7) // 80% 混白


        static let light9 = Color(hex: 0xECECFB) // 90% 混白


        static let dark1 = Color(hex: 0x383EC2) // 10% 混黑


        static let dark2 = Color(hex: 0x3237AC) // 20% 混黑


        static let onPrimary = Color.white
    }
    
    /// 状态色
    enum Status {
        static let success = Color(hex: 0x18BC37) // $im-color-success


        static let warning = Color(hex: 0xF3A73F) // $im-color-warning


        static let danger = Color(hex: 0xE43D33) // $im-color-danger


        static let error = Color(hex: 0xE43D33) // 别名


        static let info = Color(hex: 0x8F939C) // $im-color-info


        static let online = Color(hex: 0x18BC37) // 在线状态


    }
    
    /// 文字色 - $im-text-color
    enum Text {
        static let primary = Color(hex: 0x000000) // $im-text-color


        static let secondary = Color(hex: 0x6A6A6A) // $im-text-color-light


        static let hint = Color(hex: 0x909399) // $im-text-color-lighter


        static let lighter = Color(hex: 0x909399) // 别名


        static let tertiary = hint // 第三层级文字


        static let disabled = Color(hex: 0xC7C7C7) // $im-text-color-lighter-extra


    }
    
    /// 边框色 - $im-border
    enum Border {
        static let `default` = Color(hex: 0xF0F0F0) // $im-border


        static let light = Color(hex: 0xEDEDED) // $im-border-light


        static let lighter = Color(hex: 0xDCDCDC) // $im-border-lighter


        static let lighterExtra = Color(hex: 0xB9B9B9) // $im-border-lighter-extra


        static let divider = Color(hex: 0xF0F0F0)
    }
    
    /// 背景色 - $im-bg
    enum Background {
        static let `default` = Color(hex: 0xF8F9FF) // $im-bg


        static let active = Color(hex: 0xF7F8FC) // $im-bg-active


        static let activeDark = Color(hex: 0xECECFB) // $im-bg-active-dark


        static let input = Color(hex: 0xFAFAFA) // $im-bg-input


        static let white = Color.white
        static let surface = Color.white
        static let surfaceVariant = Color(hex: 0xF0F0F0)
        static let surfaceElevated = Color.white // 轻量卡片/浮层背景


        static let chat = Color(hex: 0xF6F8FA) // 聊天背景色


    }

    /// 轻量填充色
    enum Fill {
        static let secondary = Background.input
    }

    /// 阴影色
    enum Shadow {
        static let elevation1 = Color(hex: 0x000000, alpha: 0.08)
    }
    
    /// 在线状态
    enum Online {
        static let online = Color(hex: 0x18BC37) // 绿色


        static let offline = Color(hex: 0x9E9E9E)
    }
    
    /// 消息气泡
    enum Bubble {
        static let `self` = Color(hex: 0x3E45D7) // 主色


        static let other = Color(hex: 0xF0F0F0) // 浅灰


        static let textSelf = Color.white
        static let textOther = Color(hex: 0x000000)
    }
    
    /// 角标
    enum Badge {
        static let background = Color(hex: 0xE43D33) // danger 红色


        static let text = Color.white
        static let dnd = Color(hex: 0x9E9E9E) // 免打扰灰色点


    }
    
    /// 会话列表
    enum Chat {
        static let topBackground = Color(hex: 0xF7F8FC) // $im-bg-active


    }
    
    /// 菜单图标背景色
    enum MenuIcon {
        static let profile = Color(hex: 0x6561A4) // 紫色 - 个人资料


        static let security = Color(hex: 0x5DAA31) // 绿色 - 账号安全


        static let settings = Color(hex: 0x1E1342) // 深蓝 - 通用设置


        static let complaint = Color(hex: 0x3D13C3) // 紫色 - 我的投诉


        static let about = Color(hex: 0xEF975D) // 橙色 - 关于我们


        static let cache = Color(hex: 0xF3A73F) // 橙色 - 缓存


    }
    
    /// 性别图标色
    enum Sex {
        static let male = Color(hex: 0x3E45D7) // 主色蓝


        static let female = Color(hex: 0xE43D33) // 危险红


    }
    
    /// Tab 导航
    enum Tab {
        static let active = Color(hex: 0x3E45D7) // 选中 = 主色


        static let inactive = Color(hex: 0x909399) // 未选中


    }
    
    /// 标签色
    enum Tag {
        static let official = Color(hex: 0xE43D33) // 红色官方标签


        static let company = Color(hex: 0xFA9D3B) // 企业标签橙色


    }
}

// - Color Extension

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 8) & 0xff) / 255,
            blue: Double(hex & 0xff) / 255,
            opacity: alpha
        )
    }
}
