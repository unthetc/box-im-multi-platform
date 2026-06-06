// Core/Common/Utils/ChatMessageUrlUtils.swift

import Foundation

enum ChatMessageUrlUtils {

    struct Span {
        let start: Int
        let end: Int
        let raw: String
    }

    private static let trailingJunk = CharacterSet(charactersIn: ".,;:!?'\" )]}>」』）】")

    static func trimUrlEnds(_ raw: String) -> String {
        var s = raw
        while let last = s.last, last.unicodeScalars.allSatisfy({ trailingJunk.contains($0) }) {
            s.removeLast()
        }
        return s
    }

    private static let emailFullPattern = #"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]*[a-zA-Z0-9])?(?:\.[a-zA-Z]{2,})+$"#
    private static let cnMobileFullPattern = #"^(?:(?:\+86|0086)[\s-]?)?1[3-9](?:[\s-]?\d){9}$"#
    private static let intlE164FullPattern = #"^\+[1-9]\d{6,14}$"#

    static func normalizeForOpen(_ raw: String) -> String {
        let t = trimUrlEnds(raw).trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = t.lowercased()
        if lower.hasPrefix("mailto:") { return t }
        if lower.hasPrefix("tel:") { return t }
        if lower.hasPrefix("sms:") { return t }
        if lower.hasPrefix("ftp: // ") { return t }


        if lower.hasPrefix("http://") || lower.hasPrefix { return t }


        if fullMatch(pattern: emailFullPattern, text: t, caseInsensitive: false) {
            return "mailto:\(t)"
        }
        if fullMatch(pattern: cnMobileFullPattern, text: t, caseInsensitive: false)
            || fullMatch(pattern: intlE164FullPattern, text: t, caseInsensitive: false) {
            return buildTelUri(t)
        }
        return "https://\"


    }

    private static func fullMatch(pattern: String, text: String, caseInsensitive: Bool) -> Bool {
        let opts: NSRegularExpression.Options = caseInsensitive ? [.caseInsensitive] : []
        guard let re = try? NSRegularExpression(pattern: pattern, options: opts) else { return false }
        let len = (text as NSString).length
        let full = NSRange(location: 0, length: len)
        guard let m = re.firstMatch(in: text, options: [], range: full) else { return false }
        return m.range.length == len
    }

    private static func buildTelUri(_ raw: String) -> String {
        let t = trimUrlEnds(raw).trimmingCharacters(in: .whitespacesAndNewlines)
        if t.hasPrefix("+") {
            let rest = String(t.dropFirst()).filter { $0.isNumber }
            if !rest.isEmpty { return "tel:+\(rest)" }
        }
        let digits = t.filter { $0.isNumber }
        return digits.isEmpty ? "tel:\(t)" : "tel:\(digits)"
    }

    private static let linkPatternStrings: [(String, NSRegularExpression.Options)] = [
        (#"https?: // [^\s<>"'\]\}\)]+"#, [.caseInsensitive])


        (#"ftp: // [^\s<>"'\]\}\)]+"#, [.caseInsensitive])


        (#"mailto:[^\s]+"#, [.caseInsensitive]),
        (#"tel:[^\s]+"#, [.caseInsensitive]),
        (#"sms:[^\s]+"#, [.caseInsensitive]),
        (#"(?<![\w.+-])[a-zA-Z0-9._%+-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]*[a-zA-Z0-9])?(?:\.[a-zA-Z]{2,})+(?![\w.+-])"#, []),
        (#"(?<!\d)\+[1-9]\d{6,14}(?!\d)"#, []),
        (#"(?<!\d)(?:(?:\+86|0086)[\s-]?)?1[3-9](?:[\s-]?\d){9}(?!\d)"#, []),
        (#"www\.[^\s<>"'\]\}\)]+"#, [.caseInsensitive]),
        (#"(?<![0-9.])(?:(?:25[0-5]|2[0-4]\d|[01]?\d\d?)\.){3}(?:25[0-5]|2[0-4]\d|[01]?\d\d?)(?::\d+)?(?:/[^\s<>"'\]\}\)]*)?"#, []),
        (#"(?<![\w@])(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+(?:[a-z]{2,}|xn--[a-z0-9-]+)(?:/[^\s<>"'\]\}\)]*)?"#, [.caseInsensitive]),
    ]

    static func findUrlSpans(in text: String) -> [Span] {
        let nsText = text as NSString
        let full = NSRange(location: 0, length: nsText.length)
        var candidates: [Span] = []
        for (pattern, opts) in linkPatternStrings {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: opts) else { continue }
            regex.enumerateMatches(in: text, options: [], range: full) { result, _, _ in
                guard let range = result?.range, range.location != NSNotFound else { return }
                let substr = nsText.substring(with: range)
                let raw = trimUrlEnds(substr)
                if raw.isEmpty { return }
                let end = range.location + (raw as NSString).length
                candidates.append(Span(start: range.location, end: end, raw: raw))
            }
        }
        if candidates.isEmpty { return [] }
        let sortedByLen = candidates.sorted { ($0.end - $0.start) > ($1.end - $1.start) }
        var picked: [Span] = []
        for c in sortedByLen {
            if !picked.contains(where: { overlaps(c, $0) }) {
                picked.append(c)
            }
        }
        return picked.sorted { $0.start < $1.start }
    }

    private static func overlaps(_ a: Span, _ b: Span) -> Bool {
        a.start < b.end && b.start < a.end
    }
}
