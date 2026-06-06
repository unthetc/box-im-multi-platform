package com.boxim.core.common.state

import android.content.Context
import android.util.Log
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import javax.inject.Inject
import javax.inject.Singleton

/** 新消息提示事件 */
data class MessageTipEvent(
    val chatId: String,
    val chatName: String,
    val messageType: Int,
    val content: String,
    val isGroup: Boolean = false
)

@Singleton
class GlobalStateManager @Inject constructor(
    @ApplicationContext private val context: Context
) {
    companion object {
        private const val TAG = "BoxIM"
    }

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    @Volatile
    private var refreshChatsPending = false
    private var refreshChatsJob: Job? = null

    
    private val _totalUnreadCount = MutableStateFlow(0)
    val totalUnreadCount: StateFlow<Int> = _totalUnreadCount.asStateFlow()

    private val _friendRequestCount = MutableStateFlow(0)
    val friendRequestCount: StateFlow<Int> = _friendRequestCount.asStateFlow()

    
    private val _isLoadingOfflineMessages = MutableStateFlow(false)
    val isLoadingOfflineMessages: StateFlow<Boolean> = _isLoadingOfflineMessages.asStateFlow()

    
    private val _isAppInitialized = MutableStateFlow(false)
    val isAppInitialized: StateFlow<Boolean> = _isAppInitialized.asStateFlow()

    
    private val _refreshChatsEvent = MutableSharedFlow<Unit>(replay = 0)
    val refreshChatsEvent: SharedFlow<Unit> = _refreshChatsEvent.asSharedFlow()

    private val _refreshFriendsEvent = MutableSharedFlow<Unit>(replay = 0)
    val refreshFriendsEvent: SharedFlow<Unit> = _refreshFriendsEvent.asSharedFlow()

    private val _refreshGroupsEvent = MutableSharedFlow<Unit>(replay = 0)
    val refreshGroupsEvent: SharedFlow<Unit> = _refreshGroupsEvent.asSharedFlow()

    // 用户信息刷新事件
    private val _refreshUserInfoEvent = MutableSharedFlow<Unit>(replay = 0)
    val refreshUserInfoEvent: SharedFlow<Unit> = _refreshUserInfoEvent.asSharedFlow()

    
    private val _userBannedEvent = MutableSharedFlow<String>(replay = 0)
    val userBannedEvent: SharedFlow<String> = _userBannedEvent.asSharedFlow()

    private val _userUnregisteredEvent = MutableSharedFlow<Unit>(replay = 0)
    val userUnregisteredEvent: SharedFlow<Unit> = _userUnregisteredEvent.asSharedFlow()

    private val _forceLogoutEvent = MutableSharedFlow<String>(replay = 0)
    val forceLogoutEvent: SharedFlow<String> = _forceLogoutEvent.asSharedFlow()

    private val _messageTipEvent = MutableSharedFlow<MessageTipEvent>(replay = 0)
    val messageTipEvent: SharedFlow<MessageTipEvent> = _messageTipEvent.asSharedFlow()


    fun updateTotalUnreadCount(count: Int) {
        _totalUnreadCount.value = count
    }

    fun incrementUnreadCount() {
        _totalUnreadCount.value++
    }

    fun updateFriendRequestCount(count: Int) {
        Log.d(TAG, "[GlobalState] 更新好友请求角标: $count")
        _friendRequestCount.value = count
    }

    fun setLoadingOfflineMessages(loading: Boolean) {
        _isLoadingOfflineMessages.value = loading
    }

    fun setAppInitialized(initialized: Boolean) {
        _isAppInitialized.value = initialized
    }


    fun notifyRefreshChats(force: Boolean = false) {
        if (force) {
            refreshChatsJob?.cancel()
            refreshChatsPending = false
            scope.launch {
                _refreshChatsEvent.emit(Unit)
            }
            return
        }
        if (refreshChatsPending) {
            return
        }
        refreshChatsPending = true
        refreshChatsJob = scope.launch {
            // 合并短时间内的重复 refresh，降低初始化与重连时的刷新风暴
            delay(150)
            _refreshChatsEvent.emit(Unit)
            refreshChatsPending = false
            refreshChatsJob = null
        }
    }

    fun notifyRefreshFriends() {
        Log.d(TAG, "[GlobalState] 触发刷新好友列表")
        val subscribers = _refreshFriendsEvent.subscriptionCount.value
        if (subscribers == 0) {
            return
        }
        scope.launch {
            _refreshFriendsEvent.emit(Unit)
        }
    }

    fun notifyRefreshGroups() {
        Log.d(TAG, "[GlobalState] 触发刷新群聊列表")
        val subscribers = _refreshGroupsEvent.subscriptionCount.value
        if (subscribers == 0) {
            return
        }
        scope.launch {
            _refreshGroupsEvent.emit(Unit)
        }
    }

    fun notifyRefreshUserInfo() {
        Log.d(TAG, "[GlobalState] 触发刷新用户信息")
        scope.launch {
            _refreshUserInfoEvent.emit(Unit)
        }
    }


    fun notifyUserBanned(reason: String) {
        Log.d(TAG, "[GlobalState] 用户被封禁: $reason")
        scope.launch {
            _userBannedEvent.emit(reason)
        }
    }

    fun notifyUserUnregistered() {
        Log.d(TAG, "[GlobalState] 用户账号已注销(WS 54)")
        scope.launch {
            _userUnregisteredEvent.emit(Unit)
        }
    }

    fun notifyForceLogout(reason: String = "账号在其他设备登录") {
        Log.d(TAG, "[GlobalState] 强制登出: $reason")
        scope.launch {
            _forceLogoutEvent.emit(reason)
        }
    }

    fun notifyNewMessage(event: MessageTipEvent) {
        Log.d(TAG, "[GlobalState] 新消息提示: chatId=${event.chatId}, type=${event.messageType}")
        scope.launch {
            _messageTipEvent.emit(event)
        }
    }

    
    private var _forwardMessages: List<Any>? = null
    val forwardMessages: List<Any>?
        get() = _forwardMessages
    
    private var _forwardSelectedUserIds: Set<Long>? = null
    val forwardSelectedUserIds: Set<Long>?
        get() = _forwardSelectedUserIds
    
    fun setForwardMessages(messages: List<Any>) {
        _forwardMessages = messages
        Log.d(TAG, "[转发] 设置转发消息: ${messages.size} 条")
    }
    
    fun setForwardSelectedUserIds(userIds: Set<Long>) {
        _forwardSelectedUserIds = userIds
        Log.d(TAG, "[转发] 设置选中用户: ${userIds.size} 个")
    }
    
    fun clearForwardMessages() {
        _forwardMessages = null
        _forwardSelectedUserIds = null
        Log.d(TAG, "[转发] 清除转发消息")
    }

    
data class ShareGroupInfo(
        val groupId: Long,
        val groupName: String,
        val headImage: String?
    )
    
    private var _shareGroupInfo: ShareGroupInfo? = null
    val shareGroupInfo: ShareGroupInfo?
        get() = _shareGroupInfo
    
    fun setShareGroupInfo(groupId: Long, groupName: String, headImage: String?) {
        _shareGroupInfo = ShareGroupInfo(groupId, groupName, headImage)
        Log.d(TAG, "[分享群聊] 设置群信息: groupId=$groupId, groupName=$groupName")
    }
    
    fun clearShareGroupInfo() {
        _shareGroupInfo = null
        Log.d(TAG, "[分享群聊] 清除群信息")
    }


data class ShareUserCardInfo(
        val userId: Long,
        val nickName: String,
        val headImage: String?
    )

    private var _shareUserCardInfo: ShareUserCardInfo? = null
    val shareUserCardInfo: ShareUserCardInfo?
        get() = _shareUserCardInfo

    fun setShareUserCardInfo(userId: Long, nickName: String, headImage: String?) {
        _shareUserCardInfo = ShareUserCardInfo(userId, nickName, headImage)
        Log.d(TAG, "[分享用户名片] 设置用户信息: userId=$userId, nickName=$nickName")
    }

    fun clearShareUserCardInfo() {
        _shareUserCardInfo = null
        Log.d(TAG, "[分享用户名片] 清除用户信息")
    }
    
    
    private val _groupTopMessageEvent = MutableSharedFlow<Pair<Long, Long?>>(replay = 0)
    val groupTopMessageEvent: SharedFlow<Pair<Long, Long?>> = _groupTopMessageEvent.asSharedFlow()
    
    fun notifyGroupTopMessageChanged(groupId: Long, messageId: Long?) {
        Log.d(TAG, "[置顶消息] 通知更新: groupId=$groupId, messageId=$messageId")
        scope.launch {
            _groupTopMessageEvent.emit(Pair(groupId, messageId))
        }
    }


    fun clear() {
        Log.d(TAG, "[GlobalState] 清理全局状态")
        _totalUnreadCount.value = 0
        _friendRequestCount.value = 0
        _isLoadingOfflineMessages.value = false
        _isAppInitialized.value = false
        _forwardMessages = null
    }
}
