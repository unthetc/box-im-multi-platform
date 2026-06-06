// Core/UI/Theme/BoxImIcons.swift

import SwiftUI

/**
 /**
  /**
   /**
    /**
     /**
      * 使用方式
      * Image
      * BoxImIcons.image)
      */
enum BoxImIcons {
    
    /// 导航图标
    enum Navigation {
        static let back = "chevron.left"
        static let close = "xmark"
        static let more = "ellipsis"
        static let chevronRight = "chevron.right"
        static let downCircle = "chevron.down.circle.fill"
        static let add = "plus"
        static let search = "magnifyingglass"
        static let refresh = "arrow.clockwise"
        static let down = "chevron.down"
    }
    
    /// Tab 导航图标
    enum Tab {
        // 消息 - 使用气泡图标
        static let messageFilled = "bubble.left.and.bubble.right.fill"
        static let messageOutlined = "bubble.left.and.bubble.right"
        // 好友 - 使用双人图标
        static let friendFilled = "person.2.fill"
        static let friendOutlined = "person.2"
        // 群聊 - 使用三人图标
        static let groupFilled = "rectangle.stack.person.crop.fill"
        static let groupOutlined = "rectangle.stack.person.crop"
        // 我的 - 使用单人带圆圈图标
        static let mineFilled = "person.crop.circle.fill"
        static let mineOutlined = "person.crop.circle"
    }
    
    /// 操作图标
    enum Action {
        static let edit = "pencil"
        static let delete = "trash"
        static let addCircle = "plus.circle"
        static let share = "square.and.arrow.up"
        static let check = "checkmark"
        static let star = "star.fill"
        static let report = "exclamationmark.triangle"
        static let copy = "doc.on.doc"
        static let quote = "quote.bubble"
        static let forward = "arrowshape.turn.up.right"
        static let mergeForward = "square.stack"
        static let recall = "arrow.uturn.backward"
        static let multiSelect = "checkmark.square"
    }
    
    /// 用户相关图标
    enum User {
        static let person = "person.fill"
        static let personOutline = "person"
        static let personSlash = "person.slash"
        static let personAdd = "person.badge.plus"
        static let personRemove = "person.badge.minus"
        static let qrCode = "qrcode"
        static let security = "lock.shield.fill"
        static let lock = "lock.fill"
        static let online = "circle.fill"
    }
    
    /// 群组相关图标
    enum Group {
        static let group = "person.3.fill"
        static let groupOutline = "person.3"
        static let groupAdd = "person.3.fill"
    }
    
    /// 聊天相关图标
    enum Chat {
        static let send = "paperplane.fill"
        static let emojiFilled = "face.smiling.fill"
        static let emoji = "face.smiling"
        static let at = "at"
        static let waveform = "waveform"
        static let image = "photo"
        static let camera = "camera.fill"
        static let file = "doc.fill"
        static let voice = "mic.fill"
        static let location = "location.fill"
        static let play = "play.fill"
        static let pause = "pause.fill"
        /// 视频消息 / 收藏中的视频
        static let video = "video.fill"
        static let videoMessage = "film.fill"
        static let receipt = "doc.text.fill"
        static let mute = "speaker.slash.fill"
        static let unmute = "speaker.wave.2.fill"
        static let playCircle = "play.circle.fill"
    }
    
    /// 通话相关图标
    enum Call {
        static let phone = "phone.fill"
        static let call = "phone.fill"
        static let videoCall = "video.fill"
        /// 群视频 / 多人通话
        static let groupVideoCall = "person.3.fill"
        static let videoOff = "video.slash.fill"
        static let mic = "mic.fill"
        static let micOff = "mic.slash.fill"
        static let speakerOn = "speaker.wave.3.fill"
        static let speakerOff = "speaker.slash.fill"
        static let cameraSwitch = "camera.rotate"
        static let hangup = "phone.down.fill"
        /// 最小化到浮窗
        static let floating = "arrow.up.right.and.arrow.down.left.square"
    }
    
    /// 设置相关图标
    enum Settings {
        static let settings = "gearshape.fill"
        static let settingsOutline = "gearshape"
        static let language = "character.book.closed"
        static let shield = "shield.fill"
        static let info = "info.circle.fill"
        static let notifications = "bell.fill"
        static let notificationsOutline = "bell"
        static let notificationsOff = "bell.slash.fill"
        static let dnd = "bell.slash.fill"
        static let about = "info.circle.fill"
        static let cache = "trash.fill"
    }
    
    /// 联系方式图标
    enum Contact {
        static let phone = "phone.fill"
        static let email = "envelope.fill"
    }
    
    /// 扫描相关图标
    enum Scan {
        static let qrScanner = "qrcode.viewfinder"
        static let qrCode = "qrcode"
        static let photoLibrary = "photo.on.rectangle"
    }
    
    /// 状态相关图标
    enum Status {
        static let warning = "exclamationmark.triangle.fill"
        static let warningCircle = "exclamationmark.circle.fill"
        static let error = "xmark.circle.fill"
        static let circle = "circle"
        static let success = "checkmark.circle.fill"
        static let schedule = "clock.fill"
        static let check = "checkmark"
        static let doneAll = "checkmark.circle.fill"
        static let cancel = "xmark.circle.fill"
        static let top = "pin.fill"
        static let topSlash = "pin.slash.fill"
        static let mute = "bell.slash.fill"
        static let sending = "clock"
        static let sent = "checkmark"
        static let read = "checkmark.circle"
    }
    
    /// 输入相关图标
    enum Input {
        static let visibility = "eye.fill"
        static let visibilityOff = "eye.slash.fill"
        static let clear = "xmark.circle.fill"
        static let keyboard = "keyboard"
        static let delete = "delete.left"
        static let password = "lock.fill" // 密码输入图标


        static let phone = "phone.fill" // 手机号输入图标


        static let email = "envelope.fill" // 邮箱输入图标


        static let code = "number.circle.fill" // 验证码输入图标


    }
    
    /// 文件相关图标
    enum File {
        static let file = "doc.fill"
        static let fileOutline = "doc"
        static let document = "doc.text.fill"
        static let image = "photo.fill"
        static let camera = "camera.fill"
        static let cameraOutline = "camera"
        static let download = "arrow.down.circle.fill"
        static let downloadOutline = "arrow.down.circle"
        static let downloadCompact = "arrow.down.to.line.compact"
        static let folder = "folder.fill"
    }
    
    /// 菜单图标
    enum Menu {
        static let profile = "person.fill"
        static let security = "lock.shield.fill"
        static let settings = "gearshape.fill"
        static let complaint = "exclamationmark.bubble.fill"
        static let language = "globe"
        static let about = "info.circle.fill"
        static let cache = "trash.fill"
        static let logout = "rectangle.portrait.and.arrow.right"
    }
    
    // - Empty State
    /// 空状态图标
    enum Empty {
        static let message = "message.fill"
        static let friend = "person.2.fill"
        static let group = "person.3.fill"
        static let search = "magnifyingglass"
        static let request = "person.badge.clock"
    }
}

// - Image Extension

extension Image {
    /// 便捷创建图标
    static func boxImIcon(_ name: String) -> Image {
        Image(systemName: name)
    }
}
