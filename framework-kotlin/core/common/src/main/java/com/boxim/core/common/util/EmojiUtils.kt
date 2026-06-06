package com.boxim.core.common.util

/**
 /**
  /**
   /**
    /**
     /**
      * common/emotion.js
      * 统一管理表情列表和表情码转换
      */
object EmojiUtils {
    
val emojiList = listOf(
        "憨笑", "媚眼", "开心", "坏笑", "可怜", "爱心", "笑哭", "拍手", "惊喜", "打气",
        "大哭", "流泪", "饥饿", "难受", "健身", "示爱", "色色", "眨眼", "暴怒", "惊恐",
        "思考", "头晕", "大吐", "酷笑", "翻滚", "享受", "鼻涕", "快乐", "雀跃", "微笑",
        "贪婪", "红心", "粉心", "星星", "大火", "眼睛", "音符", "叹号", "问号", "绿叶",
        "燃烧", "喇叭", "警告", "信封", "房子", "礼物", "点赞", "举手", "喝彩", "点头",
        "摇头", "偷瞄", "庆祝", "疾跑", "打滚", "惊吓", "起跳"
    )
    
    private val emojiUnicodeMap = mapOf(
        "憨笑" to "😁", "媚眼" to "😘", "开心" to "😄", "坏笑" to "😏", "可怜" to "🥺",
        "爱心" to "❤️", "笑哭" to "😂", "拍手" to "👏", "惊喜" to "😲", "打气" to "💪",
        "大哭" to "😭", "流泪" to "😢", "饥饿" to "😋", "难受" to "😣", "健身" to "🏃",
        "示爱" to "😍", "色色" to "😜", "眨眼" to "😉", "暴怒" to "😡", "惊恐" to "😱",
        "思考" to "🤔", "头晕" to "😵", "大吐" to "🤮", "酷笑" to "😎", "翻滚" to "🤣",
        "享受" to "😌", "鼻涕" to "😤", "快乐" to "😊", "雀跃" to "🤩", "微笑" to "🙂",
        "贪婪" to "🤑", "红心" to "❤️", "粉心" to "💕", "星星" to "⭐", "大火" to "🔥",
        "眼睛" to "👀", "音符" to "🎵", "叹号" to "❗", "问号" to "❓", "绿叶" to "🍀",
        "燃烧" to "🔥", "喇叭" to "📢", "警告" to "⚠️", "信封" to "✉️", "房子" to "🏠",
        "礼物" to "🎁", "点赞" to "👍", "举手" to "🙋", "喝彩" to "🎉", "点头" to "😊",
        "摇头" to "🙅", "偷瞄" to "👀", "庆祝" to "🎊", "疾跑" to "🏃", "打滚" to "🤣",
        "惊吓" to "😨", "起跳" to "🦘"
    )
    
val emojiPattern = Regex("""#[\u4E00-\u9FA5]{1,3};""")
    
    fun toUnicode(emojiName: String): String = emojiUnicodeMap[emojiName] ?: "😀"
    
    fun codeToUnicode(emojiCode: String): String {
        val emojiName = emojiCode.removePrefix("#").removeSuffix(";")
        return emojiUnicodeMap[emojiName] ?: emojiCode
    }
    
    fun containsEmoji(content: String): Boolean = emojiPattern.containsMatchIn(content)
    
    fun transform(content: String): String = emojiPattern.replace(content) { codeToUnicode(it.value) }
}
