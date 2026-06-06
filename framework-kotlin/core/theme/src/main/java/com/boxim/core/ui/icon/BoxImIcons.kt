package com.boxim.core.ui.icon

import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.Chat
import androidx.compose.material.icons.automirrored.filled.Reply
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.automirrored.filled.VolumeOff
import androidx.compose.material.icons.automirrored.filled.VolumeUp
import androidx.compose.material.icons.automirrored.outlined.Chat
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Call
import androidx.compose.material.icons.filled.CameraAlt
import androidx.compose.material.icons.filled.Cancel
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.CheckBox
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.ChevronRight
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.ContentCopy
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Description
import androidx.compose.material.icons.filled.DoneAll
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.Email
import androidx.compose.material.icons.filled.EmojiEmotions
import androidx.compose.material.icons.filled.Error
import androidx.compose.material.icons.filled.FilterNone
import androidx.compose.material.icons.filled.FormatQuote
import androidx.compose.material.icons.filled.Forward
import androidx.compose.material.icons.filled.FlipCameraIos
import androidx.compose.material.icons.filled.HeadsetMic
import androidx.compose.material.icons.filled.Group
import androidx.compose.material.icons.filled.GroupAdd
import androidx.compose.material.icons.filled.Groups
import androidx.compose.material.icons.filled.Image
import androidx.compose.material.icons.filled.Info
import androidx.compose.material.icons.filled.InsertDriveFile
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.KeyboardVoice
import androidx.compose.material.icons.filled.Layers
import androidx.compose.material.icons.filled.LocationOn
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.Mic
import androidx.compose.material.icons.filled.MicOff
import androidx.compose.material.icons.filled.MoreHoriz
import androidx.compose.material.icons.filled.Movie
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.NotificationsOff
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.PersonAdd
import androidx.compose.material.icons.filled.PersonRemove
import androidx.compose.material.icons.filled.Phone
import androidx.compose.material.icons.filled.CallEnd
import androidx.compose.material.icons.filled.PhotoCamera
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.QrCode
import androidx.compose.material.icons.filled.QrCodeScanner
import androidx.compose.material.icons.filled.Receipt
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.filled.Replay
import androidx.compose.material.icons.filled.Report
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.Security
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.SaveAlt
import androidx.compose.material.icons.filled.Share
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.Translate
import androidx.compose.material.icons.filled.Videocam
import androidx.compose.material.icons.filled.VideocamOff
import androidx.compose.material.icons.filled.Visibility
import androidx.compose.material.icons.filled.VisibilityOff
import androidx.compose.material.icons.filled.VoiceOverOff
import androidx.compose.material.icons.filled.RecordVoiceOver
import androidx.compose.material.icons.filled.Warning
import androidx.compose.material.icons.outlined.CameraAlt
import androidx.compose.material.icons.outlined.Group
import androidx.compose.material.icons.outlined.Notifications
import androidx.compose.material.icons.outlined.Person
import androidx.compose.ui.graphics.vector.ImageVector

/**
 /**
  /**
   /**
    /**
     /**
      * 使用方式
      * Icon(
      * imageVector = BoxImIcons.Navigation.Back
      * contentDescription = null
      * )
      */
object BoxImIcons {

object Navigation {
        val Back: ImageVector = Icons.AutoMirrored.Filled.ArrowBack
        val Close: ImageVector = Icons.Filled.Close
        val More: ImageVector = Icons.Filled.MoreHoriz
        val ChevronRight: ImageVector = Icons.Filled.ChevronRight
        val Add: ImageVector = Icons.Filled.Add
        val Search: ImageVector = Icons.Filled.Search
        val Refresh: ImageVector = Icons.Filled.Refresh
        val Down: ImageVector = Icons.Filled.KeyboardArrowDown
    }

object Tab {
        val MessageFilled: ImageVector = Icons.AutoMirrored.Filled.Chat
        val MessageOutlined: ImageVector = Icons.AutoMirrored.Outlined.Chat
        val FriendFilled: ImageVector = Icons.Filled.Person
        val FriendOutlined: ImageVector = Icons.Outlined.Person
        val GroupFilled: ImageVector = Icons.Filled.Group
        val GroupOutlined: ImageVector = Icons.Outlined.Group
        val MineFilled: ImageVector = Icons.Filled.Person
        val MineOutlined: ImageVector = Icons.Outlined.Person
    }

object Action {
        val Add: ImageVector = Icons.Filled.Add
        val Edit: ImageVector = Icons.Filled.Edit
        val Delete: ImageVector = Icons.Filled.Delete
        val Share: ImageVector = Icons.Filled.Share
        val Reply: ImageVector = Icons.AutoMirrored.Filled.Reply
        val Check: ImageVector = Icons.Filled.Check
        val Star: ImageVector = Icons.Filled.Star
        val Report: ImageVector = Icons.Filled.Report
        val Copy: ImageVector = Icons.Filled.ContentCopy
        val Quote: ImageVector = Icons.Filled.FormatQuote
        val Forward: ImageVector = Icons.Filled.Forward
        val MergeForward: ImageVector = Icons.Filled.Layers
        val Recall: ImageVector = Icons.Filled.Replay
        val MultiSelect: ImageVector = Icons.Filled.CheckBox
        val Refresh: ImageVector = Icons.Filled.Refresh
    }

object User {
        val Person: ImageVector = Icons.Filled.Person
        val PersonAdd: ImageVector = Icons.Filled.PersonAdd
        val Remove: ImageVector = Icons.Filled.PersonRemove // 移除成员


        val QrCode: ImageVector = Icons.Filled.QrCode
        val Security: ImageVector = Icons.Filled.Security
        val Lock: ImageVector = Icons.Filled.Lock
        val Online: ImageVector = Icons.Filled.CheckCircle // 在线状态


    }

object Group {
        val Group: ImageVector = Icons.Filled.Group
        val GroupAdd: ImageVector = Icons.Filled.GroupAdd
    }

object Chat {
        val Send: ImageVector = Icons.AutoMirrored.Filled.Send
        val Emoji: ImageVector = Icons.Filled.EmojiEmotions
        val Image: ImageVector = Icons.Filled.Image
        val Camera: ImageVector = Icons.Filled.PhotoCamera
        val File: ImageVector = Icons.Filled.Description
        val Voice: ImageVector = Icons.Filled.KeyboardVoice
        val Location: ImageVector = Icons.Filled.LocationOn
        val Play: ImageVector = Icons.Filled.PlayArrow
        val Pause: ImageVector = Icons.Filled.Close // 使用 Close 作为暂停


        val Rewind: ImageVector = Icons.Filled.Replay
        val Forward: ImageVector = Icons.Filled.Forward
        val Video: ImageVector = Icons.Filled.Movie
        val Receipt: ImageVector = Icons.Filled.Receipt
        val Mute: ImageVector = Icons.Filled.VoiceOverOff // 禁言


        val Unmute: ImageVector = Icons.Filled.RecordVoiceOver // 取消禁言


    }

object Call {
        val Phone: ImageVector = Icons.Filled.Phone
        val Call: ImageVector = Icons.Filled.Call
        val Hangup: ImageVector = Icons.Filled.CallEnd
        val VideoCall: ImageVector = Icons.Filled.Videocam
        val Video: ImageVector = Icons.Filled.Videocam
        val Audio: ImageVector = Icons.Filled.Call
        val VideoOff: ImageVector = Icons.Filled.VideocamOff
        val Mic: ImageVector = Icons.Filled.Mic
        val MicOff: ImageVector = Icons.Filled.MicOff
        val SpeakerOn: ImageVector = Icons.AutoMirrored.Filled.VolumeUp
        val SpeakerOff: ImageVector = Icons.AutoMirrored.Filled.VolumeOff
object Settings {
        val Settings: ImageVector = Icons.Filled.Settings
        val Language: ImageVector = Icons.Filled.Translate
        val Info: ImageVector = Icons.Filled.Info
        val Notifications: ImageVector = Icons.Filled.Notifications
        val NotificationsOutlined: ImageVector = Icons.Outlined.Notifications
        val NotificationsOff: ImageVector = Icons.Filled.NotificationsOff
        val Dnd: ImageVector = Icons.Filled.NotificationsOff // 免打扰


        val QrCode: ImageVector = Icons.Filled.QrCode // 二维码


    }

object Contact {
        val Phone: ImageVector = Icons.Filled.Phone
        val Email: ImageVector = Icons.Filled.Email
    }

object Scan {
        val QrScanner: ImageVector = Icons.Filled.QrCodeScanner
        val QrCode: ImageVector = Icons.Filled.QrCode
    }

object Status {
        val Warning: ImageVector = Icons.Filled.Warning
        val Error: ImageVector = Icons.Filled.Error
        val Success: ImageVector = Icons.Filled.CheckCircle
        val Schedule: ImageVector = Icons.Filled.Schedule
        val Check: ImageVector = Icons.Filled.Check
        val DoneAll: ImageVector = Icons.Filled.DoneAll
        val Cancel: ImageVector = Icons.Filled.Cancel
        val Top: ImageVector = Icons.Filled.Star // 置顶图标


        val Mute: ImageVector = Icons.Filled.NotificationsOff // 免打扰图标


    }

object Empty {
        val Message: ImageVector = Icons.AutoMirrored.Filled.Chat
    }

object Input {
        val Visibility: ImageVector = Icons.Filled.Visibility
        val VisibilityOff: ImageVector = Icons.Filled.VisibilityOff
    }

object File {
        val File: ImageVector = Icons.Filled.InsertDriveFile
        val Description: ImageVector = Icons.Filled.Description
        val Image: ImageVector = Icons.Filled.Image
        val Camera: ImageVector = Icons.Filled.PhotoCamera
        val CameraOutlined: ImageVector = Icons.Outlined.CameraAlt
        val Download: ImageVector = Icons.Filled.SaveAlt
    }

object Groups {
        val Groups: ImageVector = Icons.Filled.Groups
    }
}
