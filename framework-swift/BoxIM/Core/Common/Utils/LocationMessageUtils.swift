import Foundation
import CoreLocation

/// 位置消息解析/组装工具
/// content 约定 JSON
/// - lat: Double
/// - lon: Double
/// - accuracy: Double?
/// - placeName: String?
enum LocationMessageUtils {
    
    struct LocationMessageInfo: Equatable {
        let lat: Double
        let lon: Double
        let accuracy: Double?
        let placeName: String?
    }
    
    /// 判断 content 是否符合位置消息格式
    static func isLocationMessageContent(_ content: String) -> Bool {
        parseLocationInfo(fromTextContent: content) != nil
    }
    
    /// 从 text content 解析位置消息信息
    static func parseLocationInfo(fromTextContent content: String) -> LocationMessageInfo? {
        let raw = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard raw.count >= 2, raw.hasPrefix("{") else { return nil }
        
        guard let data = raw.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data, options: []) else {
            return nil
        }
        guard let dict = obj as? [String: Any] else { return nil }
        
        // 兼容：既支持顶层 lat/lon，也支持 {"location":{lat,lon}}
        let locDict = dict["location"] as? [String: Any]
        
        func doubleValue(_ v: Any?) -> Double? {
            if let n = v as? NSNumber { return n.doubleValue }
            if let d = v as? Double { return d }
            if let s = v as? String { return Double(s) }
            return nil
        }
        
        let lat = doubleValue(dict["lat"] ?? locDict?["lat"])
        let lon = doubleValue(dict["lon"] ?? locDict?["lon"])
        guard let lat, let lon else { return nil }
        
        // 允许 但通常会被认为无效；这里按需返回 nil
        if lat == 0, lon == 0 { return nil }
        
        let accuracy = doubleValue(dict["accuracy"] ?? locDict?["accuracy"])
        let placeName = (dict["placeName"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        
        return LocationMessageInfo(lat: lat, lon: lon, accuracy: accuracy, placeName: placeName?.isEmpty == false ? placeName : nil)
    }
    
    /// 组装位置消息 content
    static func buildLocationTextContent(
        lat: Double,
        lon: Double,
        accuracy: Double? = nil,
        placeName: String? = nil
    ) -> String {
        var payload: [String: Any] = [
            "lat": lat,
            "lon": lon
        ]
        if let accuracy, accuracy > 0 {
            payload["accuracy"] = accuracy
        }
        if let placeName, !placeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            payload["placeName"] = placeName
        }
        if let data = try? JSONSerialization.data(withJSONObject: payload, options: []),
           let s = String(data: data, encoding: .utf8) {
            return s
        }
        return "{\"lat\":\(lat),\"lon\":\(lon)}"
    }
    
    /// 用于展示的“约略地址/位置”文案
    static func displayLabel(from info: LocationMessageInfo) -> String {
        if let pn = info.placeName, !pn.isEmpty {
            return pn
        }
        // 无地名时：只展示约略坐标，避免硬编码中文文案
        return "\(roundedCoord(info.lat)), \(roundedCoord(info.lon))"
    }
    
    /// 位置详情
    static func displayDetail(from info: LocationMessageInfo) -> String? {
        if let acc = info.accuracy, acc > 0 {
            return "±\(Int(acc))m"
        }
        // 若没有 accuracy，则不再展示第二行，避免无地名/无精度时重复展示坐标
        return nil
    }
    
    private static func roundedCoord(_ value: Double) -> String {
        // 为“约略位置”做简化：保留 3 位小数
        let v = (value * 1000.0).rounded() / 1000.0
        return String(format: "%.3f", v)
    }

    /// 用于反向地理编码的“更细地址”拼装
    static func buildPlaceName(from placemark: CLPlacemark) -> String? {
        func norm(_ s: String?) -> String? {
            guard let s else { return nil }
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? nil : t
        }

        let streetName = norm(placemark.thoroughfare)
        let streetNumber = norm(placemark.subThoroughfare)
        let street: String? = {
            guard let streetName else { return streetNumber }
            if let streetNumber {
                // 中文地址通常无空格
                return streetName + streetNumber
            }
            return streetName
        }()

        // placemark.name 往往是 POI 名称，放在街道之后提升可读性
        let parts: [String] = [
            street,
            norm(placemark.name),
            norm(placemark.subLocality), // 区/县的更细层级


            norm(placemark.locality), // 市


            norm(placemark.administrativeArea) // 省


        ]
            .compactMap { $0 }

        guard !parts.isEmpty else { return nil }
        return parts.joined(separator: "")
    }
}

