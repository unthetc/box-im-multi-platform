package com.boxim.core.common.util

object ChatMessageUrlUtils {

    data class UrlSpan(val start: Int, val end: Int, val raw: String)

    private val trailingJunk = charArrayOf(
        '.', ',', ';', ':', '!', '?', '\'', '"', ')', ']', '}', '>', '」', '』', '）', '】'
    )

    fun trimUrlEnds(raw: String): String {
        var s = raw
        while (s.isNotEmpty() && s.last() in trailingJunk) {
            s = s.dropLast(1)
        }
        return s
    }

    private val intlE164FullMatch = Regex("""^\+[1-9]\d{6,14}$""")

    fun normalizeForOpen(raw: String): String {
        val t = trimUrlEnds(raw).trim()
        return when {
            t.startsWith("mailto:", ignoreCase = true) -> t
            t.startsWith("tel:", ignoreCase = true) -> t
            t.startsWith("sms:", ignoreCase = true) -> t
            t.startsWith("ftp: // ", ignoreCase = true) -> t


            t.startsWith("http://", ignoreCase = true) || t.startsWith -> t


            emailFullMatch.matches(t) -> "mailto:$t"
            cnMobileFullMatch.matches(t) || intlE164FullMatch.matches(t) -> buildTelUri(t)
            else -> "https://$t"


        }
    }

    private fun buildTelUri(raw: String): String {
        val t = trimUrlEnds(raw).trim()
        if (t.startsWith("+")) {
            val rest = t.drop(1).filter { it.isDigit() }
            if (rest.isNotEmpty()) return "tel:+$rest"
        }
        val digits = t.filter { it.isDigit() }
        return if (digits.isNotEmpty()) "tel:$digits" else "tel:$t"
    }

    private val linkPatterns: List<Regex> = listOf(
        Regex("""https?: // [^\s<>"'\]\}\)]+""", RegexOption.IGNORE_CASE)


        Regex("""ftp: // [^\s<>"'\]\}\)]+""", RegexOption.IGNORE_CASE)


        Regex("""mailto:[^\s]+""", RegexOption.IGNORE_CASE),
        Regex("""tel:[^\s]+""", RegexOption.IGNORE_CASE),
        Regex("""sms:[^\s]+""", RegexOption.IGNORE_CASE),
        // 裸邮箱
        Regex(
            """(?<![\w.+-])[a-zA-Z0-9._%+-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]*[a-zA-Z0-9])?(?:\.[a-zA-Z]{2,})+(?![\w.+-])"""
        ),
        // 国际 E.164
        Regex("""(?<!\d)\+[1-9]\d{6,14}(?!\d)"""),
        // 中国大陆手机
        Regex("""(?<!\d)(?:(?:\+86|0086)[\s-]?)?1[3-9](?:[\s-]?\d){9}(?!\d)"""),
        Regex("""www\.[^\s<>"'\]\}\)]+""", RegexOption.IGNORE_CASE),
        Regex(
            """(?<![0-9.])(?:(?:25[0-5]|2[0-4]\d|[01]?\d\d?)\.){3}(?:25[0-5]|2[0-4]\d|[01]?\d\d?)(?::\d+)?(?:/[^\s<>"'\]\}\)]*)?"""
        ),
        Regex(
            """(?<![\w@])(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+(?:[a-z]{2,}|xn--[a-z0-9-]+)(?:/[^\s<>"'\]\}\)]*)?""",
            RegexOption.IGNORE_CASE
        ),
    )

    fun findUrlSpans(text: String): List<UrlSpan> {
        val candidates = mutableListOf<UrlSpan>()
        for (pattern in linkPatterns) {
            pattern.findAll(text).forEach { m ->
                val raw = trimUrlEnds(text.substring(m.range.first, m.range.last + 1))
                if (raw.isEmpty()) return@forEach
                val end = m.range.first + raw.length
                candidates.add(UrlSpan(m.range.first, end, raw))
            }
        }
        if (candidates.isEmpty()) return emptyList()
        val sortedByLen = candidates.sortedByDescending { it.end - it.start }
        val picked = mutableListOf<UrlSpan>()
        for (c in sortedByLen) {
            if (picked.none { overlaps(c, it) }) {
                picked.add(c)
            }
        }
        return picked.sortedBy { it.start }
    }

    private fun overlaps(a: UrlSpan, b: UrlSpan): Boolean =
        a.start < b.end && b.start < a.end
}
