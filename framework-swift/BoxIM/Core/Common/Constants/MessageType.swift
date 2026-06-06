// Core/Common/Constants/MessageType.swift

import Foundation

/// 消息类型枚举
enum MessageType: Int, Codable {
    case text = 0 // 文本消息


    case image = 1 // 图片消息


    case file = 2 // 文件消息


    case audio = 3 // 语音消息


    case video = 4 // 视频消息


    case userCard = 5 // 用户名片


    case groupCard = 6 // 群名片


    case sticker = 7 // 表情包


    case mergeForward = 8 // 合并转发消息


    case location = 9 // 位置消息


    
    case recall = 10 // 撤回消息


    case readed = 11 // 已读消息


    case receipt = 12 // 消息回执


    
    case tipTime = 20 // 时间提示


    case tipText = 21 // 系统文字提示


    
    case loading = 30 // 加载中占位


    
    case actRtVoice = 40 // 语音通话动作记录


    case actRtVideo = 41 // 视频通话动作记录


    
    case userBanned = 50 // 用户被封禁


    case systemMessage = 53 // 系统消息


    case userUnreg = 54 // 用户账号已注销


    
    case friendReqApply = 70 // 好友申请



    case friendReqReject = 72 // 拒绝好友申请


    case friendReqRecall = 73 // 撤回好友申请


    case friendNew = 80 // 新增好友


    case friendDel = 81 // 删除好友


    case friendOnline = 82 // 好友在线状态


    case friendDnd = 83 // 好友免打扰设置


    case friendTop = 84 // 好友置顶设置


    
    case groupNew = 90 // 新增群


    case groupDel = 91 // 删除群


    case groupTopMessage = 92 // 群置顶消息


    case groupDnd = 93 // 群免打扰设置


    case groupTop = 94 // 群置顶设置


    case groupAllMuted = 95 // 群全体禁言


    case groupMemberMuted = 96 // 群成员禁言


    
    case rtcSetupVoice = 100 // 语音通话发起


    case rtcSetupVideo = 101 // 视频通话发起


    case rtcAccept = 102 // 接受通话


    case rtcReject = 103 // 拒绝通话


    case rtcCancel = 104 // 取消通话


    case rtcFailed = 105 // 通话失败


    case rtcHandup = 106 // 挂断通话


    case rtcOffer = 107 // WebRTC Offer


    case rtcAnswer = 108 // WebRTC Answer


    case rtcCandidate = 109 // WebRTC ICE Candidate


    
    case rtcGroupSetup = 200 // 群通话发起


    case rtcGroupAccept = 201 // 接受群通话


    case rtcGroupReject = 202 // 拒绝群通话


    case rtcGroupFailed = 203 // 群通话失败


    case rtcGroupCancel = 204 // 取消群通话


    case rtcGroupQuit = 205 // 退出群通话


    case rtcGroupInvite = 206 // 群通话邀请


    case rtcGroupJoin = 207 // 加入群通话


    case rtcGroupOffer = 208 // 群通话 Offer


    case rtcGroupAnswer = 209 // 群通话 Answer


    case rtcGroupCandidate = 210 // 群通话 ICE Candidate


    case rtcGroupDevice = 211 // 群通话设备变化


    case rtcGroupInfo = 212 // 群通话信息


    
    /// 是否为普通消息
    /// type >= 0 && type < 10
    static func isNormal(_ type: Int) -> Bool {
        return type >= 0 && type < 10
    }

    static func isMultiSelectSelectable(_ type: Int) -> Bool {
        switch type {
        case text.rawValue, image.rawValue, video.rawValue, file.rawValue, audio.rawValue,
             userCard.rawValue, groupCard.rawValue, mergeForward.rawValue, location.rawValue:
            return true
        default:
            return false
        }
    }
    
    /// 是否为提示消息
    /// type >= 20 && type < 30
    static func isTip(_ type: Int) -> Bool {
        return type >= 20 && type < 30
    }
    
    /// 是否为动作消息
    /// type >= 40 && type < 50
    static func isAction(_ type: Int) -> Bool {
        return type >= 40 && type < 50
    }
    
    /// 是否为 RTC 私聊消息
    /// type >= 100 && type < 200
    static func isRtcPrivate(_ type: Int) -> Bool {
        return type >= 100 && type < 200
    }
    
    /// 是否为 RTC 群聊消息
    /// type >= 200 && type < 300
    static func isRtcGroup(_ type: Int) -> Bool {
        return type >= 200 && type < 300
    }
    
    /// 是否为任意 RTC 消息
    static func isRtc(_ type: Int) -> Bool {
        return isRtcPrivate(type) || isRtcGroup(type)
    }
    
    /// 是否为系统消息
    static func isSystem(_ type: Int) -> Bool {
        return type >= 50 && type < 60
    }
    
    /// 是否为好友相关消息
    static func isFriend(_ type: Int) -> Bool {
        return type >= 70 && type < 90
    }
    
    /// 是否为群组相关消息
    static func isGroup(_ type: Int) -> Bool {
        return type >= 90 && type < 100
    }
    
    /// 获取消息类型描述
    /// getTypeDesc
    static func getTypeDesc(_ type: Int) -> String {
        switch type {
        case text.rawValue: return "" // 文本消息直接显示内容


        case image.rawValue: return L("msg_type_image")
        case file.rawValue: return L("msg_type_file")
        case audio.rawValue: return L("msg_type_voice")
        case video.rawValue: return L("msg_type_video")
        case userCard.rawValue: return "[\(L("msg_user_card"))]"
        case groupCard.rawValue: return "[\(L("msg_group_card"))]"
        case location.rawValue: return L("msg_type_location")
        case sticker.rawValue: return L("msg_type_sticker")
        case recall.rawValue: return "[\(L("msg_recalled"))]"
        case actRtVoice.rawValue: return L("msg_type_voice_call")
        case actRtVideo.rawValue: return L("msg_type_video_call")
        case systemMessage.rawValue: return L("msg_type_system_message")
        default: return L("msg_type_message")
        }
    }
}

/// 消息状态枚举
enum MessageStatus: Int, Codable {
    case failed = -2 // 发送失败


    case sending = -1 // 发送中


    case pending = 0 // 未送达


    case delivered = 1 // 已送达


    case recall = 2 // 已撤回


    case readed = 3 // 消息已读


}

/// 用户状态定义
enum UserState: Int, Codable {
    case offline = 0 // 离线


    case free = 1 // 空闲


    case busy = 2 // 忙碌


}

/// 终端类型定义
enum TerminalType: Int, Codable {
    case web = 0 // Web 端


    case app = 1 // App 端


}

/// 好友请求状态定义
enum RequestStatus: Int, Codable {
    case pending = 1 // 待处理



    case rejected = 3 // 拒绝


    case expired = 4 // 过期


}

/// RTC 消息类型常量
struct RtcMessageType {
    // 私聊 RTC
    static let rtcSetupVoice = 100
    static let rtcSetupVideo = 101
    static let rtcAccept = 102
    static let rtcReject = 103
    static let rtcCancel = 104
    static let rtcFailed = 105
    static let rtcHandup = 106
    static let rtcOffer = 107
    static let rtcAnswer = 108
    static let rtcCandidate = 109
    
    // 群聊 RTC
    static let rtcGroupSetup = 200
    static let rtcGroupAccept = 201
    static let rtcGroupReject = 202
    static let rtcGroupFailed = 203
    static let rtcGroupCancel = 204
    static let rtcGroupQuit = 205
    static let rtcGroupInvite = 206
    static let rtcGroupJoin = 207
    static let rtcGroupOffer = 208
    static let rtcGroupAnswer = 209
    static let rtcGroupCandidate = 210
    static let rtcGroupDevice = 211
    static let rtcGroupInfo = 212
}
