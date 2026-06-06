// Feature/Chat/Data/Model/StickerModels.swift

import Foundation

struct StickerAlbum: Codable, Identifiable {
    let id: Int64
    let name: String?
    /// 部分服务端字段名
    let cover: String?
    let logoUrl: String?
    /// 服务端可能省略，缺省时为 0
    let count: Int

    enum CodingKeys: String, CodingKey {
        case id, name, cover, logoUrl, count
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int64.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name)
        cover = try c.decodeIfPresent(String.self, forKey: .cover)
        logoUrl = try c.decodeIfPresent(String.self, forKey: .logoUrl)
        count = try c.decodeIfPresent(Int.self, forKey: .count) ?? 0
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encodeIfPresent(name, forKey: .name)
        try c.encodeIfPresent(cover, forKey: .cover)
        try c.encodeIfPresent(logoUrl, forKey: .logoUrl)
        try c.encode(count, forKey: .count)
    }

    var tabImageUrl: String? {
        if let u = logoUrl?.trimmingCharacters(in: .whitespacesAndNewlines), !u.isEmpty {
            return u
        }
        if let coverStr = cover?.trimmingCharacters(in: .whitespacesAndNewlines), !coverStr.isEmpty {
            return coverStr
        }
        return nil
    }
}

/// 表情
struct StickerItem: Decodable, Identifiable {
    let id: Int64
    let albumId: Int64?
    let name: String?
    let url: String?
    /// 自定义表情等接口可能只返回 `imageUrl`
    let imageUrl: String?
    let thumbUrl: String?

    enum CodingKeys: String, CodingKey {
        case id, stickerId, albumId, name, url, imageUrl, thumbUrl
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let v = try c.decodeIfPresent(Int64.self, forKey: .id) {
            id = v
        } else if let v = try c.decodeIfPresent(Int64.self, forKey: .stickerId) {
            id = v
        } else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "StickerItem requires id or stickerId")
            )
        }
        albumId = try c.decodeIfPresent(Int64.self, forKey: .albumId)
        name = try c.decodeIfPresent(String.self, forKey: .name)
        url = try c.decodeIfPresent(String.self, forKey: .url)
        imageUrl = try c.decodeIfPresent(String.self, forKey: .imageUrl)
        thumbUrl = try c.decodeIfPresent(String.self, forKey: .thumbUrl)
    }

    /// 网格缩略图
    var displayThumbURL: String? {
        let s = thumbUrl ?? imageUrl ?? url
        let t = s?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (t?.isEmpty == false) ? t : nil
    }

    var sendImageURL: String? {
        let s = imageUrl ?? url
        let t = s?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (t?.isEmpty == false) ? t : nil
    }
}
