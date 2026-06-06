package com.boxim.core.common.util

import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

object TimeUtils {

    private val fullDateFormat = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.getDefault())
    private val timeFormat = SimpleDateFormat("HH:mm", Locale.getDefault())
    private val dateFormat = SimpleDateFormat("MM-dd", Locale.getDefault())
    private val yearDateFormat = SimpleDateFormat("yyyy-MM-dd", Locale.getDefault())

    fun formatChatTime(timestamp: Long): String {
        if (timestamp <= 0) return ""

        val date = Date(timestamp)
        val now = Calendar.getInstance()
        val target = Calendar.getInstance().apply { time = date }

        return when {
            // 今天
            isSameDay(now, target) -> timeFormat.format(date)
            // 昨天
            isYesterday(now, target) -> "昨天 ${timeFormat.format(date)}"
            // 本周
            isSameWeek(now, target) -> {
                val weekDay = getWeekDay(target.get(Calendar.DAY_OF_WEEK))
                "$weekDay ${timeFormat.format(date)}"
            }
            // 今年
            isSameYear(now, target) -> "${dateFormat.format(date)} ${timeFormat.format(date)}"
            // 其他
            else -> "${yearDateFormat.format(date)} ${timeFormat.format(date)}"
        }
    }

    fun formatSessionTime(timestamp: Long): String {
        if (timestamp <= 0) return ""

        val date = Date(timestamp)
        val now = Calendar.getInstance()
        val target = Calendar.getInstance().apply { time = date }

        return when {
            isSameDay(now, target) -> timeFormat.format(date)
            isYesterday(now, target) -> "昨天"
            isSameWeek(now, target) -> getWeekDay(target.get(Calendar.DAY_OF_WEEK))
            isSameYear(now, target) -> dateFormat.format(date)
            else -> yearDateFormat.format(date)
        }
    }

    fun formatDuration(seconds: Int): String {
        val hours = seconds / 3600
        val minutes = (seconds % 3600) / 60
        val secs = seconds % 60

        return if (hours > 0) {
            String.format("%02d:%02d:%02d", hours, minutes, secs)
        } else {
            String.format("%02d:%02d", minutes, secs)
        }
    }

    fun formatVoiceDuration(seconds: Int): String {
        return if (seconds < 60) {
            "${seconds}\""
        } else {
            val minutes = seconds / 60
            val secs = seconds % 60
            "${minutes}'${secs}\""
        }
    }

    fun formatFileSize(bytes: Long): String {
        return when {
            bytes < 1024 -> "${bytes}B"
            bytes < 1024 * 1024 -> String.format("%.1fKB", bytes / 1024.0)
            bytes < 1024 * 1024 * 1024 -> String.format("%.1fMB", bytes / (1024.0 * 1024))
            else -> String.format("%.2fGB", bytes / (1024.0 * 1024 * 1024))
        }
    }

    fun currentTimeMillis(): Long = System.currentTimeMillis()

    private fun isSameDay(c1: Calendar, c2: Calendar): Boolean {
        return c1.get(Calendar.YEAR) == c2.get(Calendar.YEAR) &&
               c1.get(Calendar.DAY_OF_YEAR) == c2.get(Calendar.DAY_OF_YEAR)
    }

    private fun isYesterday(now: Calendar, target: Calendar): Boolean {
        val yesterday = (now.clone() as Calendar).apply {
            add(Calendar.DAY_OF_YEAR, -1)
        }
        return isSameDay(yesterday, target)
    }

    private fun isSameWeek(c1: Calendar, c2: Calendar): Boolean {
        return c1.get(Calendar.YEAR) == c2.get(Calendar.YEAR) &&
               c1.get(Calendar.WEEK_OF_YEAR) == c2.get(Calendar.WEEK_OF_YEAR)
    }

    private fun isSameYear(c1: Calendar, c2: Calendar): Boolean {
        return c1.get(Calendar.YEAR) == c2.get(Calendar.YEAR)
    }

    private fun getWeekDay(dayOfWeek: Int): String {
        return when (dayOfWeek) {
            Calendar.SUNDAY -> "周日"
            Calendar.MONDAY -> "周一"
            Calendar.TUESDAY -> "周二"
            Calendar.WEDNESDAY -> "周三"
            Calendar.THURSDAY -> "周四"
            Calendar.FRIDAY -> "周五"
            Calendar.SATURDAY -> "周六"
            else -> ""
        }
    }
}

