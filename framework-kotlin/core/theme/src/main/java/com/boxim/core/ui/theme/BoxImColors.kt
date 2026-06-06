package com.boxim.core.ui.theme

import androidx.compose.ui.graphics.Color

/**
 /**
  /**
   /**
    /**
     /**
      * color = BoxImColors.Primary.main
      * background = BoxImColors.Background.default
      */
object BoxImColors {

object Primary {
        val main = Color(0xFF3E45D7) // 主色


        val light3 = Color(0xFF787DE3) // 30% 混白


        val light5 = Color(0xFF9FA2EB) // 50% 混白


        val light9 = Color(0xFFECECFB) // 90% 混白


        val onPrimary = Color.White
    }

object Status {
        val success = Color(0xFF18BC37) // $im-color-success


        val warning = Color(0xFFF3A73F) // $im-color-warning


        val danger = Color(0xFFE43D33) // $im-color-danger


        val error = Color(0xFFE43D33) // 别名


        val info = Color(0xFF8F939C) // $im-color-info


        val online = Color(0xFF18BC37) // 在线状态


    }

object Text {
        val primary = Color(0xFF000000) // $im-text-color


        val secondary = Color(0xFF6A6A6A) // $im-text-color-light — 次要说明、空状态副文案


        val hint = Color(0xFF909399) // $im-text-color-lighter — 预览/占位/更弱层级


        val tertiary = hint // 第三层级文字


        val disabled = Color(0xFFC7C7C7) // $im-text-color-lighter-extra


    }

object Border {
        val default = Color(0xFFF0F0F0) // $im-border


        val divider = Color(0xFFF0F0F0)
        val strong = Color(0xFFEDEDED) // $im-border-light


    }

object Background {
        val default = Color(0xFFF8F9FF) // $im-bg


        val active = Color(0xFFF7F8FC) // $im-bg-active


        val activeDark = Color(0xFFECECFB) // $im-bg-active-dark = primary-light-9


        val input = Color(0xFFFAFAFA) // $im-bg-input


        val white = Color.White
        val surface = Color.White
        val surfaceVariant = Color(0xFFF0F0F0)
        val surfaceElevated = Color.White // 轻量卡片/浮层背景


        val chat = Color(0xFFF6F8FA) // 聊天背景色 - .chat-msg background: #f6f8fa


    }

    object Chat {
        // 置顶背景：轻强调即可，避免太深影响整体干净度
        val topBackground = Background.active
    }

    object MenuIcon {
        val profile = Color(0xFF6561A4)
        val security = Color(0xFF5DAA31)
        val settings = Color(0xFF1E1342)
        val complaint = Color(0xFF3D13C3)
        val about = Color(0xFFEF975D)
        val cache = Color(0xFFF3A73F)

        // 会话列表滑动动作色
        val dnd = Color(0xFF9E9E9E)
        val danger = Status.danger
    }

object Fill {
        val secondary = Background.input
    }

object Shadow {
        val elevation1 = Color(0x14000000) // 8% 黑


    }


object Badge {
        val background = Color(0xFFE43D33) // danger 红色


        val text = Color.White
    }

object Sex {
        val male = Color(0xFF3E45D7) // 主色蓝


        val female = Color(0xFFE43D33) // 危险红


    }

object Tab {
        val active = Color(0xFF3E45D7) // 选中 = 主色


        val inactive = Color(0xFF909399) // 未选中


    }

object Tag {
        val official = Color(0xFFE43D33) // 红色官方标签


    }
}
