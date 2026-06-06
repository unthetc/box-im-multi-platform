package com.boxim.feature.chat.domain.parser

/**
 /**
  /**
   /**
    /**
     /**
      * - 去掉 "IM:" / "IM：" 前缀
      * - 将 "#{bk002:1240}" / "#bk008:1250}" 这类占位符替换为 "bk002" / "bk008"
      * 该实现用于统一 repository 与 UI 展示层口径，确保行为一致
      */
object SystemTipSanitizer {
    fun sanitize(raw: String): String {
        var text = raw.trim()
        if (text.startsWith("IM:")) {
            text = text.removePrefix("IM:").trim()
        } else if (text.startsWith("IM：")) {
            text = text.removePrefix("IM：").trim()
        }
        val regex = Regex("#\\{?([^}:#]+):[^}#]*\\}")
        text = regex.replace(text) { matchResult ->
            matchResult.groupValues.getOrNull(1) ?: ""
        }
        return text.replace(Regex("\\s{2,}"), " ").trim()
    }
}
