package com.boxim.core.common.constants

object MessageType {
    const val TEXT = 0 // 文本消息


    const val IMAGE = 1 // 图片消息


    const val FILE = 2 // 文件消息


    const val AUDIO = 3 // 语音消息


    const val VOICE = 3 // 语音消息

    const val VIDEO = 4 // 视频消息


    const val USER_CARD = 5 // 用户名片


    const val GROUP_CARD = 6 // 群名片


    const val STICKER = 7 // 表情包


    const val MERGE_FORWARD = 8 // 合并转发消息


    const val LOCATION = 9 // 位置消息


    
    const val RECALL = 10 // 撤回消息


    const val READED = 11 // 已读消息


    const val RECEIPT = 12 // 消息回执



    const val TIP_TIME = 20 // 时间提示


    const val TIP_TEXT = 21 // 系统文字提示



    const val LOADING = 30 // 加载中占位



    const val ACT_RT_VOICE = 40 // 语音通话动作记录


    const val ACT_RT_VIDEO = 41 // 视频通话动作记录



    const val USER_BANNED = 50 // 用户被封禁


    const val SYSTEM_MESSAGE = 53 // 系统消息


    const val USER_UNREG = 54 // 用户账号已注销



    const val FRIEND_REQ_APPLY = 70 // 好友申请



    const val FRIEND_REQ_REJECT = 72 // 拒绝好友申请


    const val FRIEND_REQ_RECALL = 73 // 撤回好友申请


    const val FRIEND_NEW = 80 // 新增好友


    const val FRIEND_DEL = 81 // 删除好友


    const val FRIEND_ONLINE = 82 // 好友在线状态


    const val FRIEND_DND = 83 // 好友免打扰设置


    const val FRIEND_TOP = 84 // 好友置顶设置



    const val GROUP_NEW = 90 // 新增群


    const val GROUP_DEL = 91 // 删除群


    const val GROUP_TOP_MESSAGE = 92 // 群置顶消息


    const val GROUP_DND = 93 // 群免打扰设置


    const val GROUP_TOP = 94 // 群置顶设置


    const val GROUP_ALL_MUTED = 95 // 群全体禁言


    const val GROUP_MEMBER_MUTED = 96 // 群成员禁言



    const val RTC_SETUP_VOICE = 100 // 语音通话发起


    const val RTC_SETUP_VIDEO = 101 // 视频通话发起


    const val RTC_ACCEPT = 102 // 接受通话


    const val RTC_REJECT = 103 // 拒绝通话


    const val RTC_CANCEL = 104 // 取消通话


    const val RTC_FAILED = 105 // 通话失败


    const val RTC_HANDUP = 106 // 挂断通话


    const val RTC_OFFER = 107 // WebRTC Offer


    const val RTC_ANSWER = 108 // WebRTC Answer


    const val RTC_CANDIDATE = 109 // WebRTC ICE Candidate



    const val RTC_GROUP_SETUP = 200 // 群通话发起


    const val RTC_GROUP_ACCEPT = 201 // 接受群通话


    const val RTC_GROUP_REJECT = 202 // 拒绝群通话


    const val RTC_GROUP_FAILED = 203 // 群通话失败


    const val RTC_GROUP_CANCEL = 204 // 取消群通话


    const val RTC_GROUP_QUIT = 205 // 退出群通话


    const val RTC_GROUP_INVITE = 206 // 群通话邀请


    const val RTC_GROUP_JOIN = 207 // 加入群通话


    const val RTC_GROUP_OFFER = 208 // 群通话 Offer


    const val RTC_GROUP_ANSWER = 209 // 群通话 Answer


    const val RTC_GROUP_CANDIDATE = 210 // 群通话 ICE Candidate


    const val RTC_GROUP_DEVICE = 211 // 群通话设备变化


    const val RTC_GROUP_INFO = 212 // 群通话信息



    fun isNormalMessage(type: Int): Boolean {
        return type >= 0 && type < 10
    }

    fun isMultiSelectSelectableType(type: Int): Boolean {
        return when (type) {
            TEXT, IMAGE, VIDEO, FILE, AUDIO, USER_CARD, GROUP_CARD, MERGE_FORWARD, LOCATION -> true
            else -> false
        }
    }

    fun isTipMessage(type: Int): Boolean {
        return type >= 20 && type < 30
    }

    fun isActionMessage(type: Int): Boolean {
        return type >= 40 && type < 50
    }

    fun isRtcPrivateMessage(type: Int): Boolean {
        return type >= 100 && type < 200
    }

    fun isRtcGroupMessage(type: Int): Boolean {
        return type >= 200 && type < 300
    }

    fun isRtcMessage(type: Int): Boolean {
        return isRtcPrivateMessage(type) || isRtcGroupMessage(type)
    }

    fun isSystemMessage(type: Int): Boolean {
        return type in 50..59
    }

    fun isFriendMessage(type: Int): Boolean {
        return type in 70..89
    }

    fun isGroupMessage(type: Int): Boolean {
        return type in 90..99
    }
}

object MessageStatus {
    const val FAILED = -2 // 发送失败


    const val SENDING = -1 // 发送中


    const val PENDING = 0 // 未送达


    const val DELIVERED = 1 // 已送达


    const val RECALL = 2 // 已撤回


    const val READED = 3 // 消息已读


}

object UserState {
    const val OFFLINE = 0 // 离线


    const val FREE = 1 // 空闲


    const val BUSY = 2 // 忙碌


}

object TerminalType {
    const val WEB = 0 // Web 端


    const val APP = 1 // App 端


}

object RequestStatus {
    const val PENDING = 1 // 待处理



    const val REJECTED = 3 // 拒绝


    const val EXPIRED = 4 // 过期


}
