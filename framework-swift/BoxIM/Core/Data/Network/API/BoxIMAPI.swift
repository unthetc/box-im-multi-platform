// Core/Data/Network/API/BoxIMAPI.swift

import Foundation
import Moya

// 导入 Auth 模块的模型
// 后续可以通过模块化优化

enum BoxIMAPI {
    // 认证
    case login(userName: String, password: String, terminal: Int)
    case register(RegisterRequest) // RegisterRequest 定义在 BoxIMAPI 文件底部


    case refreshToken(token: String)
    case scanQrLogin(QrLoginRequest) // POST /qrLogin/scan


    case confirmQrLogin(QrLoginRequest)
    case cancelQrLogin(QrLoginRequest)
    case resetPassword(ResetPasswordRequest)
    case submitComplaint(ComplaintRequest)
    case getComplaintDetail(id: Int64)
    case getComplaintPage(maxPageId: Int64, status: Int)
    case getCaptchaImage // 获取图形验证码


    case verifyCaptchaImage(id: String, code: String) // 验证图形验证码


    case sendSmsCode(SendSmsCodeRequest) // 发送短信验证码


    case sendMailCode(email: String) // 发送邮件验证码



    // 用户
    case getUserInfo
    case updateUserInfo(UpdateUserRequest)
    case searchUser(keyword: String)
    case reportCid(cid: String)
    case removeCid
    case changePassword(ChangePasswordRequest)
    case bindPhone(BindPhoneRequest)
    case bindEmail(BindEmailRequest)
    case getRealNameAuthInfo
    case submitRealNameAuth(RealNameAuthRequest)

    // 好友
    case getFriendList
    case addFriend(AddFriendRequest)
    case deleteFriend(friendId: Int64)
    case updateFriend(UpdateFriendRemarkRequest)
    case getFriendRequests
    case acceptFriendRequest(requestId: Int64)
    case rejectFriendRequest(requestId: Int64)
    case recallFriendRequest(requestId: Int64)
    case findUser(userId: Int64) // GET /user/find/{userId}


    case setFriendDnd(FriendDndRequest) // PUT /friend/dnd


    case setFriendTop(FriendTopRequest) // PUT /friend/top


    case addToBlacklist(userId: Int64) // POST /blacklist/add


    case removeFromBlacklist(userId: Int64) // DELETE /blacklist/remove



    // 群组
    case getGroupList
    case createGroup(CreateGroupRequest)
    case getGroupInfo(groupId: Int64)
    case updateGroup(UpdateGroupRequest)
    case inviteMembers(groupId: Int64, userIds: [Int64])
    case removeMembers(groupId: Int64, userIds: [Int64])
    case muteMembers(MuteMembersRequest) // 禁言/取消禁言成员


    case joinGroup(groupId: Int64)  
    case joinGroupByToken(GroupJoinByTokenRequest) // 通过二维码 token 加群


    case generateGroupQrcodeToken(groupId: Int64) // 生成群二维码 token


    case generateGroupCardToken(groupId: Int64) // 生成群名片 token


    case quitGroup(groupId: Int64)
    case dismissGroup(groupId: Int64)
    case getGroupMembers(groupId: Int64)
    case setTopMessage(groupId: Int64, messageId: Int64) // 设置置顶消息


    case removeTopMessage(groupId: Int64) // 移除置顶消息


    case hideTopMessage(groupId: Int64) // 隐藏置顶消息


    case setGroupDnd(GroupDndRequest) // 设置群免打扰


    case setGroupTop(GroupTopRequest) // 设置群置顶


    case addManagers(ManagerRequest) // 添加管理员


    case removeManagers(ManagerRequest) // 移除管理员



    // 消息
    case sendPrivateMessage(MessageRequest)
    case sendGroupMessage(MessageRequest)
    case loadPrivateOffline(minId: Int64)
    case loadGroupOffline(minId: Int64)
    case markPrivateRead(friendId: Int64)
    case markGroupRead(groupId: Int64)
    case recallPrivate(messageId: Int64)
    case recallGroup(messageId: Int64)
    // 系统消息
    case getSystemMessageContent(messageId: Int64)
    case markSystemMessageReaded(maxSeqNo: Int64)

    // 文件
    case uploadImage(data: Data, fileName: String, isPermanent: Bool = false, thumbSize: Int = 200)
    case uploadFile(data: Data, fileName: String)
    case uploadVideo(data: Data, fileName: String)
    case uploadVoice(data: Data, fileName: String)
    
    // 表情包
    case getStickerAlbums
    case getStickers(albumId: Int64)
    case searchStickers(keyword: String)
    case getCustomStickers
    
    // 设备
    case registerDevice(token: String, platform: String)
    case unregisterDevice(token: String)
    
    // 系统配置
    case getSystemConfig // 获取系统配置


    
    // 用户设置
    case setManualApprove(enabled: Bool) // 设置好友申请需要验证


    case setAudioTip(enabled: Bool) // 设置消息声音提示


    case unregister // 注销账号


    
}

extension BoxIMAPI: TargetType {
    
    var baseURL: URL {
        return Config.baseURL
    }
    
    var path: String {
        switch self {
        // 认证
        case .login: return "/login"
        case .register: return "/register"
        case .refreshToken: return "/refreshToken"
        case .scanQrLogin: return "/qrLogin/scan" // POST /qrLogin/scan


        case .confirmQrLogin: return "/qrLogin/confirm" // POST /qrLogin/confirm


        case .cancelQrLogin: return "/qrLogin/cancel" // DELETE /qrLogin/cancel


        case .resetPassword: return "/resetPwd" // PUT /resetPwd


        case .submitComplaint: return "/complaint/initiate" // POST /complaint/initiate


        case .getComplaintDetail(let id): return "/complaint/info?id=\(id)" // GET /complaint/info?id=xxx


        case .getComplaintPage: return "/complaint/page" // 参数通过 task 传递，避免 URL 编码问题


        
        // 验证码
        case .getCaptchaImage: return "/captcha/img/code" // POST /captcha/img/code


        case .verifyCaptchaImage: return "/captcha/img/vertify" // GET /captcha/img/vertify?id=xxx&code=xxx


        case .sendSmsCode: return "/captcha/sms/code" // POST /captcha/sms/code


        case .sendMailCode: return "/captcha/mail/code" // POST /captcha/mail/code


        
        // 用户
        case .getUserInfo: return "/user/self"
        case .updateUserInfo: return "/user/update"
        case .searchUser: return "/user/search"
        case .reportCid: return "/user/reportCid"
        case .removeCid: return "/user/removeCid"
        case .changePassword: return "/modifyPwd" // PUT /modifyPwd


        case .bindPhone: return "/user/bindPhone" // PUT /user/bindPhone


        case .bindEmail: return "/user/bindEmail" // PUT /user/bindEmail


        case .getRealNameAuthInfo: return "/realname/auth/info" // GET /realname/auth/info


        case .submitRealNameAuth: return "/realname/auth/submit" // POST /realname/auth/submit


        case .submitComplaint: return "/complaint/initiate" // POST /complaint/initiate


        case .getComplaintDetail(let id): return "/complaint/info?id=\(id)" // GET /complaint/info?id=xxx


        case .getComplaintPage: return "/complaint/page" // 参数通过 task 传递，避免 URL 编码问题


        
        // 好友
        case .getFriendList: return "/friend/list"
        case .addFriend: return "/friend/request/apply"
        case .deleteFriend(let friendId): return "/friend/delete/\(friendId)"
        case .updateFriend: return "/friend/update/remark"
        case .getFriendRequests: return "/friend/request/list"
        case .acceptFriendRequest: return "/friend/request/approve" // POST /friend/request/approve?id=xxx


        case .rejectFriendRequest: return "/friend/request/reject" // POST /friend/request/reject?id=xxx


        case .recallFriendRequest(let requestId): return "/friend/request/recall" // POST /friend/request/recall?id=xxx


        case .findUser(let userId): return "/user/find/\(userId)" // GET /user/find/{userId}


        case .setFriendDnd: return "/friend/dnd" // PUT /friend/dnd


        case .setFriendTop: return "/friend/top" // PUT /friend/top


        case .addToBlacklist: return "/blacklist/add" // POST /blacklist/add


        case .removeFromBlacklist: return "/blacklist/remove" // DELETE /blacklist/remove


        
        // 群组
        case .getGroupList: return "/group/list"
        case .createGroup: return "/group/create"
        case .getGroupInfo(let groupId): return "/group/find/\(groupId)"
        case .updateGroup: return "/group/modify" // PUT /group/modify


        case .inviteMembers: return "/group/invite" // POST /group/invite


        case .removeMembers: return "/group/members/remove"
        case .muteMembers: return "/group/members/muted" // PUT /group/members/muted


        case .joinGroup: return "/group/join" // POST /group/join


        case .joinGroupByToken: return "/group/join" // POST /group/join


        case .generateGroupQrcodeToken(let groupId): return "/group/qrcode/token/\(groupId)" // GET /group/qrcode/token/{groupId}


        case .generateGroupCardToken(let groupId): return "/group/card/token/\(groupId)" // GET /group/card/token/{groupId}


        case .quitGroup(let groupId): return "/group/quit/\(groupId)"
        case .dismissGroup(let groupId): return "/group/delete/\(groupId)" // DELETE /group/delete/{groupId}


        case .getGroupMembers(let groupId): return "/group/members/\(groupId)"
        case .setTopMessage(let groupId, _): return "/group/setTopMessage/\(groupId)" // POST /group/setTopMessage/{groupId}?messageId=xxx


        case .removeTopMessage(let groupId): return "/group/removeTopMessage/\(groupId)"
        case .hideTopMessage(let groupId): return "/group/hideTopMessage/\(groupId)"
        case .setGroupDnd: return "/group/dnd" // PUT /group/dnd


        case .setGroupTop: return "/group/top" // PUT /group/top


        case .addManagers: return "/group/manager/add" // POST /group/manager/add


        case .removeManagers: return "/group/manager/remove" // DELETE /group/manager/remove


        
        // 消息
        case .sendPrivateMessage: return "/message/private/send"
        case .sendGroupMessage: return "/message/group/send"
        case .loadPrivateOffline: return "/message/private/loadOfflineMessage"
        case .loadGroupOffline: return "/message/group/loadOfflineMessage"
        case .markPrivateRead: return "/message/private/readed"
        case .markGroupRead: return "/message/group/readed"
        case .recallPrivate(let id): return "/message/private/recall/\(id)"
        case .recallGroup(let id): return "/message/group/recall/\(id)"
        case .getSystemMessageContent: return "/message/system/content"
        case .markSystemMessageReaded: return "/message/system/readed"
        
        // 文件
        case .uploadImage: return "/image/upload" // 修复: /file/image/upload → /image/upload


        case .uploadFile: return "/file/upload"
        case .uploadVideo: return "/video/upload" // 修复: /file/video/upload → /video/upload


        case .uploadVoice: return "/file/upload" // 修复: /file/voice/upload → /file/upload


        
        case .getStickerAlbums: return "/sticker/albums"
        case .getStickers(let albumId): return "/sticker/stickers/\(albumId)"
        case .searchStickers: return "/sticker/stickers/search"
        case .getCustomStickers: return "/sticker/custom/list"
        
        // 设备
        case .registerDevice: return "/user/device/register"
        case .unregisterDevice: return "/user/device/unregister"
        
        // 系统配置
        case .getSystemConfig: return "/system/config"
        
        // 用户设置
        case .setManualApprove: return "/user/manualApprove"
        case .setAudioTip: return "/user/audioTip"
        case .unregister: return "/unregister"
        
        }
    }
    
    var method: Moya.Method {
        switch self {
        case .login, .register, .addFriend, .createGroup,
             .inviteMembers, .joinGroup, .joinGroupByToken, .sendPrivateMessage, .sendGroupMessage,
             .uploadImage, .uploadFile, .uploadVideo, .uploadVoice, .reportCid,
             .registerDevice, .unregisterDevice,
             .acceptFriendRequest, .rejectFriendRequest, .recallFriendRequest,
             .scanQrLogin, .confirmQrLogin, .submitRealNameAuth, .submitComplaint,
             .getCaptchaImage, .sendSmsCode, .sendMailCode, // 验证码相关


             .addManagers: // 添加管理员


            return .post
        
        // 表情包 API 使用 GET
        case .getStickerAlbums, .getStickers, .searchStickers, .getCustomStickers:
            return .get

        case .generateGroupQrcodeToken, .generateGroupCardToken:
            return .get
            
        case .refreshToken, .updateUserInfo, .updateFriend,
             .updateGroup, .markPrivateRead, .markGroupRead, .markSystemMessageReaded,
             .changePassword, .bindPhone, .bindEmail, .resetPassword,
             .setFriendDnd, .setFriendTop, .setGroupDnd, .setGroupTop, // 群组设置


             .setManualApprove, .setAudioTip, // 用户设置


             .muteMembers: // 禁言/取消禁言成员


            return .put
            
        case .submitRealNameAuth, .addToBlacklist:
            return .post
            
        case .deleteFriend, .removeMembers, .recallPrivate, .recallGroup,
             .quitGroup, .dismissGroup, .cancelQrLogin, .removeFromBlacklist,
             .unregister, // 注销账号


             .removeManagers, // 移除管理员


             .removeTopMessage, .hideTopMessage, // 移除/隐藏置顶消息


             .removeCid:
            return .delete
            
        case .setTopMessage:
            return .post
        
        default:
            return .get
        }
    }
    
    var task: Moya.Task {
        switch self {
        // POST with body
        case .login(let userName, let password, let terminal):
            return .requestParameters(
                parameters: ["userName": userName, "password": password, "terminal": terminal],
                encoding: JSONEncoding.default
            )
            
        case .register(let request):
            // RegisterRequest 已移至 Feature/Auth/Data/Model/AuthModels.swift
            return .requestJSONEncodable(request)
            
        case .sendPrivateMessage(let msg), .sendGroupMessage(let msg):
            return .requestJSONEncodable(msg)
            
        case .createGroup(let request):
            return .requestJSONEncodable(request)
            
        case .updateGroup(let request):
            // 修改群资料
            return .requestJSONEncodable(request)
            
        case .addFriend(let request):
            return .requestJSONEncodable(request)
            
        case .updateFriend(let request):
            return .requestJSONEncodable(request)
            
        case .updateUserInfo(let request):
            return .requestJSONEncodable(request)
            
        case .setFriendDnd(let request):
            return .requestJSONEncodable(request)
            
        case .setFriendTop(let request):
            return .requestJSONEncodable(request)
            
        case .setGroupDnd(let request):
            return .requestJSONEncodable(request)
            
        case .setGroupTop(let request):
            return .requestJSONEncodable(request)
            
        case .addToBlacklist(let userId):
            return .requestParameters(
                parameters: ["userId": userId],
                encoding: URLEncoding.queryString
            )
            
        case .removeFromBlacklist(let userId):
            return .requestParameters(
                parameters: ["userId": userId],
                encoding: URLEncoding.queryString
            )
            
        case .changePassword(let request):
            return .requestJSONEncodable(request)
            
        case .bindPhone(let request):
            return .requestJSONEncodable(request)
            
        case .bindEmail(let request):
            return .requestJSONEncodable(request)
            
        case .submitRealNameAuth(let request):
            return .requestJSONEncodable(request)
            
        case .scanQrLogin(let request):
            return .requestJSONEncodable(request)
            
        case .confirmQrLogin(let request):
            return .requestJSONEncodable(request)
            
        case .cancelQrLogin(let request):
            return .requestJSONEncodable(request)
            
        case .resetPassword(let request):
            return .requestJSONEncodable(request)
            
        case .submitComplaint(let request):
            return .requestJSONEncodable(request)
            
        case .getCaptchaImage:
            return .requestPlain
            
        case .verifyCaptchaImage(let id, let code):
            return .requestParameters(
                parameters: ["id": id, "code": code],
                encoding: URLEncoding.queryString
            )
            
        case .sendSmsCode(let request):
            return .requestJSONEncodable(request)
            
        case .sendMailCode(let email):
            return .requestParameters(
                parameters: ["email": email],
                encoding: JSONEncoding.default
            )

        case .reportCid(let cid):
            return .requestParameters(
                parameters: ["cid": cid],
                encoding: URLEncoding.queryString
            )

        case .removeCid:
            return .requestPlain
            
        case .inviteMembers(let groupId, let userIds):
            // { groupId, friendIds }
            return .requestParameters(
                parameters: ["groupId": groupId, "friendIds": userIds],
                encoding: JSONEncoding.default
            )
        
        case .joinGroup(let groupId):
            return .requestParameters(
                parameters: ["groupId": groupId],
                encoding: JSONEncoding.default
            )

        case .joinGroupByToken(let request):
            return .requestJSONEncodable(request)

        case .generateGroupQrcodeToken, .generateGroupCardToken:
            return .requestPlain
            
        case .removeMembers(let groupId, let userIds):
            // DELETE /group/members/remove + {groupId, userIds}
            let request = RemoveMembersRequest(groupId: groupId, userIds: userIds)
            return .requestJSONEncodable(request)
            
        case .muteMembers(let request):
            // PUT /group/members/muted + {groupId, userIds, isMuted}
            return .requestJSONEncodable(request)
            
        case .addManagers(let request):
            // POST /group/manager/add + {groupId, userIds}
            return .requestJSONEncodable(request)
            
        case .removeManagers(let request):
            // DELETE /group/manager/remove + {groupId, userIds}
            return .requestJSONEncodable(request)
            
        // 好友申请操作
        case .acceptFriendRequest(let requestId):
            return .requestParameters(
                parameters: ["id": requestId],
                encoding: URLEncoding.queryString
            )
            
        case .rejectFriendRequest(let requestId):
            return .requestParameters(
                parameters: ["id": requestId],
                encoding: URLEncoding.queryString
            )
            
        case .recallFriendRequest(let requestId):
            return .requestParameters(
                parameters: ["id": requestId],
                encoding: URLEncoding.queryString
            )
            
        // GET with query
        case .searchUser(let keyword):
            return .requestParameters(
                parameters: ["name": keyword],
                encoding: URLEncoding.queryString
            )
            
        case .loadPrivateOffline(let minId), .loadGroupOffline(let minId):
            return .requestParameters(
                parameters: ["minId": minId],
                encoding: URLEncoding.queryString
            )
            
        case .setTopMessage(_, let messageId):
            // POST /group/setTopMessage/{groupId}?messageId=xxx
            return .requestParameters(
                parameters: ["messageId": messageId],
                encoding: URLEncoding.queryString
            )
            
        // uploadImage 的 query 参数移到下面的 uploadCompositeMultipart 中
        // 避免重复匹配导致文件数据丢失
            
        case .markPrivateRead(let friendId):
            return .requestParameters(
                parameters: ["friendId": friendId],
                encoding: URLEncoding.queryString
            )
            
        case .markGroupRead(let groupId):
            return .requestParameters(
                parameters: ["groupId": groupId],
                encoding: URLEncoding.queryString
            )
            
        case .getSystemMessageContent(let messageId):
            return .requestParameters(
                parameters: ["id": messageId],
                encoding: URLEncoding.queryString
            )
            
        // 投诉列表
        case .getComplaintPage(let maxPageId, let status):
            return .requestParameters(
                parameters: ["maxPageId": maxPageId, "status": status],
                encoding: URLEncoding.queryString
            )
            
        case .markSystemMessageReaded(let maxSeqNo):
            return .requestParameters(
                parameters: ["maxSeqNo": maxSeqNo],
                encoding: URLEncoding.queryString
            )
            
        // Upload
        // 使用 uploadCompositeMultipart
        case .uploadImage(let data, let fileName, let isPermanent, let thumbSize):
            let formData = MultipartFormData(
                provider: .data(data),
                name: "file",
                fileName: fileName,
                mimeType: "image/jpeg"
            )
            return .uploadCompositeMultipart(
                [formData],
                urlParameters: [
                    "isPermanent": isPermanent ? 1 : 0,
                    "thumbSize": thumbSize
                ]
            )
            
        case .uploadFile(let data, let fileName):
            let formData = MultipartFormData(
                provider: .data(data),
                name: "file",
                fileName: fileName,
                mimeType: "application/octet-stream"
            )
            return .uploadMultipart([formData])
            
        case .uploadVideo(let data, let fileName):
            let formData = MultipartFormData(
                provider: .data(data),
                name: "file",
                fileName: fileName,
                mimeType: "video/mp4"
            )
            return .uploadMultipart([formData])
            
        case .uploadVoice(let data, let fileName):
            let formData = MultipartFormData(
                provider: .data(data),
                name: "file",
                fileName: fileName,
                mimeType: "audio/mpeg"
            )
            return .uploadMultipart([formData])
            
        case .searchStickers(let keyword):
            return .requestParameters(
                parameters: ["name": keyword],
                encoding: URLEncoding.queryString
            )
            
        case .registerDevice(let token, let platform):
            return .requestParameters(
                parameters: ["deviceToken": token, "platform": platform],
                encoding: JSONEncoding.default
            )
            
        case .unregisterDevice(let token):
            return .requestParameters(
                parameters: ["deviceToken": token],
                encoding: JSONEncoding.default
            )
            
        // 系统配置
        case .getSystemConfig:
            return .requestPlain
        
        // 用户设置
        case .setManualApprove(let enabled):
            return .requestParameters(
                parameters: ["enabled": enabled],
                encoding: URLEncoding.queryString
            )
            
        case .setAudioTip(let enabled):
            return .requestParameters(
                parameters: ["enabled": enabled],
                encoding: URLEncoding.queryString
            )
            
        case .unregister:
            return .requestPlain
        
        // Token 刷新
        case .refreshToken:
            return .requestPlain // refreshToken 通过 header 传递


        
        default:
            return .requestPlain
        }
    }
    
    var headers: [String: String]? {
        return ["Content-Type": "application/json"]
    }
}

struct UpdateUserRequest: Codable {
    let id: Int64
    let userName: String
    let nickName: String?
    let headImage: String?
    let headImageThumb: String?
    let sex: Int?
    let signature: String?
    let phone: String?
    let email: String?
    let companyName: String?
    let type: Int?
    let isBanned: Bool?
    let reason: String?
    let isManualApprove: Bool?
    let isAudioTip: Bool?
    let status: Int?
    let authStatus: Int?
    let online: Bool?
}

struct AddFriendRequest: Codable {
    let friendId: Int64
    let message: String?
}

// UpdateFriendRemarkRequest moved to Feature/Friend/Presentation/FriendRemarkView.swift

struct CreateGroupRequest: Codable {
    let name: String
    let headImage: String?
    let memberIds: [Int64]
}

/// 移除成员请求
struct RemoveMembersRequest: Codable {
    let groupId: Int64
    let userIds: [Int64]
}

/// 禁言/取消禁言成员请求
struct MuteMembersRequest: Codable {
    let groupId: Int64
    let userIds: [Int64]
    let isMuted: Bool // true=禁言, false=取消禁言


}

/// 管理员请求
struct ManagerRequest: Codable {
    let groupId: Int64
    let userIds: [Int64]
}

struct BizTokenResponse: Codable {
    let token: String
    let type: Int
    let expiredIn: Int64?
}

/// 通过二维码 token 加群请求
struct GroupJoinByTokenRequest: Codable {
    let groupId: Int64
    let token: BizTokenResponse
}

/// 更新群信息请求
struct UpdateGroupRequest: Codable {
    let id: Int64
    let name: String?
    let headImage: String?
    let headImageThumb: String?
    let notice: String?
    let remarkGroupName: String?
    let remarkNickName: String?
}

struct MessageRequest: Codable {
    /// 私聊: 接收者ID
    let recvId: Int64?
    /// 群聊: 群ID
    let groupId: Int64?
    /// 消息内容
    let content: String
    /// 消息类型
    let type: Int
    /// @用户ID列表
    let atUserIds: [Int64]?
    /// 引用消息ID
    let quoteMessageId: Int64?
    /// 是否回执消息
    let receipt: Bool?
}

typealias Long = Int64

// - User Request Models

/// 修改密码请求
struct ChangePasswordRequest: Codable {
    let oldPassword: String
    let newPassword: String
    let confirmPassword: String
}

/// 绑定手机请求
struct BindPhoneRequest: Codable {
    let phone: String
    let code: String
}

/// 绑定邮箱请求
struct BindEmailRequest: Codable {
    let email: String
    let code: String
}

// - Real Name Auth Models

/// 实名认证信息响应
struct RealNameAuthInfoResponse: Codable {
    let authStatus: Int // 0-未认证 1-待审核 2-已认证 3-认证失败


    let realName: String?
    let idCardNumber: String?
    let idCardFront: String?
    let idCardBack: String?
    let authTime: String?
    let auditTime: String?
    let failReason: String?
}

/// 提交实名认证请求
struct RealNameAuthRequest: Codable {
    let realName: String
    let idCardNumber: String
    let idCardFront: String
    let idCardBack: String
}

// - QR Login Models

/// 二维码登录请求
struct QrLoginRequest: Codable {
    let qrCode: String
}

// - Captcha Models

/// 图形验证码响应
struct CaptchaImageResponse: Codable {
    let id: String // 验证码ID


    let image: String // Base64 编码的图片


}

/// 发送短信验证码请求
struct SendSmsCodeRequest: Codable {
    let phone: String
    let id: String // 图形验证码ID


    let code: String // 图形验证码


}

// - Reset Password Models

/// 重置密码请求
struct ResetPasswordRequest: Codable {
    let phone: String?
    let email: String?
    let code: String
    let mode: String // "phone" or "email"


    let password: String
    let confirmPassword: String
}

// - Complaint Models

/// 投诉请求
struct ComplaintRequest: Codable {
    let targetType: Int // 1-用户 2-群组


    let targetId: Int64
    let targetName: String
    let type: Int // 投诉原因


    let content: String
    let images: [ComplaintImage]
}

/// 投诉图片
struct ComplaintImage: Codable {
    let originUrl: String
    let thumbUrl: String
}

/// 投诉详情响应
struct ComplaintDetailResponse: Codable {
    let id: Int64
    let targetType: Int
    let targetId: Int64
    let targetName: String
    let type: Int
    let content: String
    let status: Int // 1-审核中 2-已处理


    let createTime: String
    let resolvedTime: String?
    let resolvedType: Int? // 1-违规处罚 2-暂无违规


    let resolvedSummary: String?
    let images: [ComplaintImage]?
}

/// 投诉列表项
struct ComplaintPageItem: Codable, Identifiable {
    let id: Int64
    let targetType: Int
    let targetId: Int64
    let targetName: String
    let type: Int
    let content: String
    let status: Int
    let createTime: String
    let resolvedTime: String?
    let resolvedType: Int?
    let resolvedSummary: String?
}

// - Friend Setting Models

/// 好友免打扰请求
struct FriendDndRequest: Codable {
    let friendId: Int64
    let isDnd: Bool
}

/// 好友置顶请求
struct FriendTopRequest: Codable {
    let friendId: Int64
    let isTop: Bool
}

/// 群组免打扰请求
struct GroupDndRequest: Codable {
    let groupId: Int64
    let isDnd: Bool
}

/// 群组置顶请求
struct GroupTopRequest: Codable {
    let groupId: Int64
    let isTop: Bool
}

// - System Config Models

/// 系统配置响应
struct SystemConfigResponse: Codable {
    let app: AppConfig?
    let registration: RegistrationConfig?
    let appInReview: Bool?
}

/// 应用配置
struct AppConfig: Codable {
    let name: String?
    let version: String?
}

/// 注册配置
struct RegistrationConfig: Codable {
    let enabled: Bool?
}
