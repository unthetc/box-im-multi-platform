// Core/Common/Util/TimeUtils.swift

import Foundation

/// 时间工具类
enum TimeUtils {
    
    // - Date Formatters 

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        formatter.locale = Locale(identifier: AppLanguageManager.currentCode == "en" ? "en_US" : "zh_CN")
        return formatter
    }()

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd"
        formatter.locale = Locale(identifier: AppLanguageManager.currentCode == "en" ? "en_US" : "zh_CN")
        return formatter
    }()

    private static let yearDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: AppLanguageManager.currentCode == "en" ? "en_US" : "zh_CN")
        return formatter
    }()

    private static let fullDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        formatter.locale = Locale(identifier: AppLanguageManager.currentCode == "en" ? "en_US" : "zh_CN")
        return formatter
    }()
    
    // - Format Chat Time
    
    /// 格式化聊天时间显示
    /// - Parameter timestamp: 时间戳
    /// - Returns: 格式化后的时间字符串
    static func formatChatTime(_ timestamp: Int64) -> String {
        guard timestamp > 0 else { return "" }
        
        // 转换为秒
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp) / 1000)
        let calendar = Calendar.current
        let now = Date()
        
        // 今天
        if calendar.isDateInToday(date) {
            return timeFormatter.string(from: date)
        }
        
        // 昨天
        if calendar.isDateInYesterday(date) {
            return "\(BoxImStrings.localized("time_yesterday")) \(timeFormatter.string(from: date))"
        }
        
        // 本周
        if isSameWeek(date, now) {
            let weekDay = getWeekDay(date)
            return "\(weekDay) \(timeFormatter.string(from: date))"
        }
        
        // 今年
        if isSameYear(date, now) {
            return "\(dateFormatter.string(from: date)) \(timeFormatter.string(from: date))"
        }
        
        // 其他
        return "\(yearDateFormatter.string(from: date)) \(timeFormatter.string(from: date))"
    }
    
    /// 格式化会话列表时间显示
    /// - Parameter timestamp: 时间戳
    /// - Returns: 格式化后的时间字符串
    static func formatSessionTime(_ timestamp: Int64) -> String {
        guard timestamp > 0 else { return "" }
        
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp) / 1000)
        let calendar = Calendar.current
        let now = Date()
        
        // 今天
        if calendar.isDateInToday(date) {
            return timeFormatter.string(from: date)
        }
        
        // 昨天
        if calendar.isDateInYesterday(date) {
            return BoxImStrings.localized("time_yesterday")
        }
        
        // 本周
        if isSameWeek(date, now) {
            return getWeekDay(date)
        }
        
        // 今年
        if isSameYear(date, now) {
            return dateFormatter.string(from: date)
        }
        
        // 其他
        return yearDateFormatter.string(from: date)
    }
    
    // - Format Duration
    
    /// 格式化通话时长
    /// - Parameter seconds: 秒数
    /// - Returns: 格式化后的时长字符串
    static func formatDuration(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let secs = seconds % 60
        
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, secs)
        } else {
            return String(format: "%02d:%02d", minutes, secs)
        }
    }
    
    /// 格式化语音时长
    /// - Parameter seconds: 秒数
    /// - Returns: 格式化后的时长字符串
    static func formatVoiceDuration(_ seconds: Int) -> String {
        if seconds < 60 {
            return "\(seconds)\""
        } else {
            let minutes = seconds / 60
            let secs = seconds % 60
            return "\(minutes)'\(secs)\""
        }
    }
    
    // - Format File Size
    
    /// 格式化文件大小
    /// - Parameter bytes: 字节数
    /// - Returns: 格式化后的文件大小字符串
    static func formatFileSize(_ bytes: Int64) -> String {
        if bytes < 1024 {
            return "\(bytes)B"
        } else if bytes < 1024 * 1024 {
            return String(format: "%.1fKB", Double(bytes) / 1024.0)
        } else if bytes < 1024 * 1024 * 1024 {
            return String(format: "%.1fMB", Double(bytes) / (1024.0 * 1024))
        } else {
            return String(format: "%.2fGB", Double(bytes) / (1024.0 * 1024 * 1024))
        }
    }
    
    // - Current Time
    
    /// 获取当前时间戳
    /// - Returns: 当前时间戳
    static func currentTimeMillis() -> Int64 {
        return Int64(Date().timeIntervalSince1970 * 1000)
    }
    
    // - Helper Methods
    
    /// 判断是否
    private static func isSameWeek(_ date1: Date, _ date2: Date) -> Bool {
        let calendar = Calendar.current
        let components1 = calendar.dateComponents([.year, .weekOfYear], from: date1)
        let components2 = calendar.dateComponents([.year, .weekOfYear], from: date2)
        return components1.year == components2.year && components1.weekOfYear == components2.weekOfYear
    }
    
    /// 判断是否
    private static func isSameYear(_ date1: Date, _ date2: Date) -> Bool {
        let calendar = Calendar.current
        let components1 = calendar.dateComponents([.year], from: date1)
        let components2 = calendar.dateComponents([.year], from: date2)
        return components1.year == components2.year
    }
    
    /// 获取星期几
    /// - Parameter date: 日期
    /// - Returns: 星期几字符串
    private static func getWeekDay(_ date: Date) -> String {
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: date)
        
        // 1=Sunday, 2=Monday, ..., 7=Saturday
        switch weekday {
        case 1: return L("weekday_sunday")
        case 2: return L("weekday_monday")
        case 3: return L("weekday_tuesday")
        case 4: return L("weekday_wednesday")
        case 5: return L("weekday_thursday")
        case 6: return L("weekday_friday")
        case 7: return L("weekday_saturday")
        default: return ""
        }
    }
}
