// Feature/Profile/Domain/Model/ComplaintInitiateModels.swift

import Foundation

// - Complaint Type

enum ComplaintType: Int, CaseIterable {
    case harassment = 1 // 对我造成骚扰


    case fraud = 2 // 疑似诈骗


    case badContent = 3 // 传播不良内容


    case other = 99 // 其他不正规行为


    
    var name: String {
        switch self {
        case .harassment: return L("complaint_harassment")
        case .fraud: return L("complaint_fraud")
        case .badContent: return L("complaint_bad_content")
        case .other: return L("complaint_other")
        }
    }
}

// - Complaint Image Item

struct ComplaintImageItem: Identifiable {
    let id: Int
    var originUrl: String
    var thumbUrl: String
    var status: ImageUploadStatus
    
    enum ImageUploadStatus {
        case uploading
        case success
        case failed
    }
}
