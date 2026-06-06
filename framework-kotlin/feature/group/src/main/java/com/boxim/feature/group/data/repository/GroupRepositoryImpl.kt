package com.boxim.feature.group.data.repository

import android.util.Log
import com.boxim.core.common.manager.TokenManager
import com.boxim.core.common.result.Result
import com.boxim.core.common.state.AppStateManager
import com.boxim.core.common.state.GlobalStateManager
import com.boxim.core.common.util.JsonUtils
import com.boxim.core.database.cache.MessageCacheManager
import com.boxim.core.database.dao.ChatDao
import com.boxim.core.database.dao.GroupDao
import com.boxim.core.database.dao.MessageDao
import com.boxim.core.network.api.GroupApi
import com.boxim.core.network.model.group.AllowInviteRequest
import com.boxim.core.network.model.group.AllowShareCardRequest
import com.boxim.core.network.model.group.CreateGroupRequest
import com.boxim.core.network.model.group.GroupDndRequest
import com.boxim.core.network.model.group.GroupResponse
import com.boxim.core.network.model.common.BizTokenDto
import com.boxim.core.network.model.group.JoinGroupRequest
import com.boxim.core.network.model.group.GroupJoinByTokenRequest
import com.boxim.core.network.model.group.GroupTopRequest
import com.boxim.core.network.model.group.InviteMembersRequest
import com.boxim.core.network.model.group.ManagerRequest
import com.boxim.core.network.model.group.MuteAllRequest
import com.boxim.core.network.model.group.MuteMembersRequest
import com.boxim.core.network.model.group.RemoveMembersRequest
import com.boxim.core.network.model.group.UpdateGroupRequest
import com.boxim.core.database.entity.ChatEntity
import com.boxim.core.domain.model.Group
import com.boxim.core.domain.model.GroupMember
import com.boxim.feature.group.data.model.effectiveId
import com.boxim.feature.group.data.model.toDomain
import com.boxim.feature.group.data.model.toEntity
import com.boxim.feature.group.data.model.toDomainMessage
import com.boxim.feature.group.domain.repository.GroupTopMessagePayload
import com.boxim.feature.group.domain.repository.GroupRepository
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Semaphore
import kotlinx.coroutines.sync.withPermit
import javax.inject.Inject
import javax.inject.Singleton

private const val TAG = "BoxIM"

@Singleton
class GroupRepositoryImpl @Inject constructor(
    private val groupApi: GroupApi,
    private val groupDao: GroupDao,
    private val chatDao: ChatDao,
    private val messageDao: MessageDao,
    private val messageCacheManager: MessageCacheManager,
    private val tokenManager: TokenManager,
    private val globalStateManager: GlobalStateManager,
    appStateManager: AppStateManager
) : GroupRepository {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val memberBackfillParallelism = 3

    init {
        // 注册群聊，在登录成功后自动
        appStateManager.registerGroupsSyncer {
            syncGroups()
        }
    }

    override fun observeGroups(): Flow<List<Group>> {
        return groupDao.observeAllGroups(currentUserId).map { entities ->
            entities.map { it.toDomain() }
        }
    }

    override suspend fun getGroups(): Result<List<Group>> {
        return try {
            val groups = groupDao.getAllGroups(currentUserId).map { it.toDomain() }
            Result.Success(groups)
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun syncGroups(): Result<Unit> {
        val ownerId = currentUserId
        if (ownerId == 0L) {
            Log.e(TAG, "[群聊同步] 用户未登录，跳过")
            return Result.Error(Exception("用户未登录"))
        }
        return try {
            val start = System.currentTimeMillis()
            val response = groupApi.getGroupList()
            val groupList = response.data
            if (response.isSuccess && groupList != null) {
                val clearAndInsertStart = System.currentTimeMillis()
                groupDao.clearAllGroupsByOwner(ownerId)
                val entities = groupList.map { it.toEntity(ownerId) }
                groupDao.insertGroups(entities)
                // 首次列表
                // 对 memberCount<=0 的群在后台并发补拉成员后回填，避免阻塞初始化关键路径
                val immediateCountStart = System.currentTimeMillis()
                val needBackfillGroupIds = mutableListOf<Long>()
                for (e in entities) {
                    if (e.memberCount > 0) {
                        groupDao.updateGroupMemberCount(e.id, ownerId, e.memberCount)
                    } else {
                        needBackfillGroupIds.add(e.id)
                    }
                }
                Log.d(TAG, "[群聊同步] 群成员数首轮写入完成: groups=${entities.size}, backfillPending=${needBackfillGroupIds.size}, cost=${System.currentTimeMillis() - immediateCountStart}ms")

                if (needBackfillGroupIds.isNotEmpty()) {
                    scope.launch {
                        val memberBackfillStart = System.currentTimeMillis()
                        val semaphore = Semaphore(memberBackfillParallelism)
                        val successCount = runCatching {
                            coroutineScope {
                                needBackfillGroupIds.map { groupId ->
                                    async {
                                        semaphore.withPermit {
                                            var count = 0
                                            val membersResp = runCatching { groupApi.getGroupMembers(groupId) }.getOrNull()
                                            if (membersResp?.isSuccess == true && membersResp.data != null) {
                                                val memberEntities = membersResp.data!!.map { it.toEntity(groupId, ownerId) }
                                                groupDao.deleteAllGroupMembers(groupId, ownerId)
                                                if (memberEntities.isNotEmpty()) {
                                                    groupDao.insertGroupMembers(memberEntities)
                                                }
                                                count = memberEntities.count { !it.quit }
                                            }
                                            if (count <= 0) {
                                                count = groupDao.getGroupMemberCount(groupId, ownerId)
                                            }
                                            groupDao.updateGroupMemberCount(groupId, ownerId, count)
                                            count > 0
                                        }
                                    }
                                }.awaitAll().count { it }
                            }
                        }.getOrElse {
                            Log.e(TAG, "[群聊同步] 后台成员数回填异常: ${it.message}", it)
                            0
                        }
                        Log.d(TAG, "[群聊同步] 后台成员数回填完成: groups=${needBackfillGroupIds.size}, successGroups=$successCount, parallelism=$memberBackfillParallelism, cost=${System.currentTimeMillis() - memberBackfillStart}ms")
                    }
                }
                val updateChatInfoStart = System.currentTimeMillis()
                updateGroupChatInfo(ownerId, groupList)
                Log.d(TAG, "[群聊同步] 更新会话信息完成: cost=${System.currentTimeMillis() - updateChatInfoStart}ms, total=${System.currentTimeMillis() - start}ms")
                Log.i(TAG, "[校验-群聊同步] 同步完成 群数=${entities.size}")
                Result.Success(Unit)
            } else {
                Log.e(TAG, "[群聊同步] 失败: ${response.message}")
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Log.e(TAG, "[群聊同步] 异常: ${e.message}", e)
            Result.Error(e)
        }
    }
    
    private suspend fun updateGroupChatInfo(
        ownerId: Long,
        groupList: List<GroupResponse>
    ) {
        try {
            val groupChats = chatDao.getGroupChats(ownerId)
            groupChats.forEach { chat ->
                val group = groupList.find { it.id == chat.targetId }
                if (group != null) {
                    val newShowName = group.displayName
                    val newHeadImage = group.headImageThumb ?: group.headImage
                    if (chat.showName != newShowName || chat.headImage != newHeadImage) {
                        chatDao.updateChatInfo(chat.id, ownerId, newShowName, newHeadImage)
                    }
                    val groupIsDnd = group.isDnd == true
                    if (chat.isDnd != groupIsDnd) {
                        chatDao.setDnd(chat.id, ownerId, groupIsDnd)
                    }
                    val groupIsTop = group.isTop == true
                    if (chat.isTop != groupIsTop) {
                        chatDao.setTop(chat.id, ownerId, groupIsTop, System.currentTimeMillis())
                    }
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "[群聊同步] 更新会话失败", e)
        }
    }

    override suspend fun getGroupById(groupId: Long): Result<Group?> {
        return try {
            val group = groupDao.getGroupById(groupId, currentUserId)?.toDomain()
            Result.Success(group)
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun refreshGroupInfo(groupId: Long): Result<Unit> {
        val ownerId = currentUserId
        if (ownerId == 0L) {
            Log.e(TAG, "[群信息刷新] 用户未登录，跳过 groupId=$groupId")
            return Result.Error(IllegalStateException("User not logged in"))
        }

        return try {
            val response = groupApi.getGroupInfo(groupId)
            val groupData = response.data
            if (!response.isSuccess || groupData == null) {
                Log.e(TAG, "[群信息刷新] 失败: groupId=$groupId message=${response.message}")
                return Result.Error(Exception(response.message ?: "load group info failed"))
            }

            // 1. 更新群表中的群资料
            val entity = groupData.toEntity(ownerId)
            groupDao.insertGroup(entity)

            // 2.
            updateGroupChatInfo(ownerId, listOf(groupData))

            // 3. 通知会话列表刷新
            globalStateManager.notifyRefreshChats()

            Result.Success(Unit)
        } catch (e: Exception) {
            Log.e(TAG, "[群信息刷新] 异常: groupId=$groupId, error=${e.message}", e)
            Result.Error(e)
        }
    }

    override suspend fun getGroupInfoFromApi(groupId: Long): Result<GroupTopMessagePayload> {
        return try {
            val response = groupApi.getGroupInfo(groupId)
            if (response.isSuccess && response.data != null) {
                val ownerId = currentUserId
                val topMessage = response.data!!.topMessage
                val topMessageId = response.data!!.topMessageId ?: topMessage?.effectiveId()
                val message = topMessage?.toDomainMessage(
                    chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId),
                    currentUserId = ownerId
                )
                Result.Success(
                    GroupTopMessagePayload(
                        messageId = topMessageId,
                        message = message
                    )
                )
            } else {
                Result.Success(GroupTopMessagePayload())
            }
        } catch (e: Exception) {
            Log.e(TAG, "[置顶消息] 请求失败: groupId=$groupId", e)
            Result.Error(e)
        }
    }

    override suspend fun createGroup(
        name: String,
        headImage: String?,
        headImageThumb: String?,
        ownerId: Long?
    ): Result<Long> {
        val currentOwnerId = currentUserId
        return try {
            val response = groupApi.createGroup(
                CreateGroupRequest(
                    name = name,
                    headImage = headImage,
                    headImageThumb = headImageThumb,
                    ownerId = ownerId
                )
            )
            val groupData = response.data
            if (response.isSuccess && groupData != null) {
                groupDao.insertGroup(groupData.toEntity(currentOwnerId))
                syncGroupMembers(groupData.id)
                Result.Success(groupData.id)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun updateGroup(
        groupId: Long,
        name: String?,
        notice: String?,
        headImage: String?,
        headImageThumb: String?,
        remarkGroupName: String?,
        remarkNickName: String?
    ): Result<Unit> {
        val ownerId = currentUserId
        return try {
            // PUT /group/modify, data: this.group
            val response = groupApi.updateGroup(
                UpdateGroupRequest(
                    id = groupId,
                    name = name,
                    headImage = headImage,
                    headImageThumb = headImageThumb,
                    notice = notice,
                    remarkGroupName = remarkGroupName,
                    remarkNickName = remarkNickName
                )
            )
            if (response.isSuccess && response.data != null) {
                val groupData = response.data!!
                groupDao.updateGroup(groupData.toEntity(ownerId))
                val chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
                val showName = groupData.remarkGroupName?.takeIf { it.isNotEmpty() } 
                    ?: groupData.showGroupName 
                    ?: groupData.name 
                    ?: ""
                val chatHeadImage = groupData.headImageThumb ?: groupData.headImage
                chatDao.updateChatInfo(chatId, ownerId, showName, chatHeadImage)
                globalStateManager.notifyRefreshChats()
                
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun updateRemark(groupId: Long, remark: String?): Result<Unit> =
        updateGroup(
            groupId = groupId,
            name = null,
            notice = null,
            headImage = null,
            headImageThumb = null,
            remarkGroupName = remark,
            remarkNickName = null
        )

    override suspend fun dismissGroup(groupId: Long): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = groupApi.dismissGroup(groupId)
            if (response.isSuccess) {
                groupDao.deleteGroup(groupId, ownerId)
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun quitGroup(groupId: Long): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = groupApi.quitGroup(groupId)
            if (response.isSuccess) {
                groupDao.quitGroup(groupId, ownerId)
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun joinGroup(groupId: Long): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = groupApi.joinGroup(JoinGroupRequest(groupId))
            val groupData = response.data
            if (response.isSuccess && groupData != null) {
                groupDao.insertGroup(groupData.toEntity(ownerId))
                syncGroupMembers(groupId)
                updateGroupChatInfo(ownerId, listOf(groupData))
                globalStateManager.notifyRefreshGroups()
                globalStateManager.notifyRefreshChats()
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun joinGroup(groupId: Long, token: BizTokenDto): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = groupApi.joinGroup(
                GroupJoinByTokenRequest(
                    groupId = groupId,
                    token = token
                )
            )
            val groupData = response.data
            if (response.isSuccess && groupData != null) {
                groupDao.insertGroup(groupData.toEntity(ownerId))
                syncGroupMembers(groupId)
                updateGroupChatInfo(ownerId, listOf(groupData))
                globalStateManager.notifyRefreshGroups()
                globalStateManager.notifyRefreshChats()
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun generateGroupQrcodeToken(groupId: Long): Result<BizTokenDto> {
        return try {
            val response = groupApi.generateGroupQrcodeToken(groupId)
            val token = response.data
            if (response.isSuccess && token != null) {
                Result.Success(token)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun generateGroupCardToken(groupId: Long): Result<BizTokenDto> {
        return try {
            val response = groupApi.generateGroupCardToken(groupId)
            val token = response.data
            if (response.isSuccess && token != null) {
                Result.Success(token)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override fun observeGroupMembers(groupId: Long): Flow<List<GroupMember>> {
        return groupDao.observeGroupMembers(groupId, currentUserId).map { entities ->
            entities.map { it.toDomain() }
        }
    }

    override fun observeGroupMembersIncludingQuit(groupId: Long): Flow<List<GroupMember>> {
        return groupDao.observeGroupMembersIncludingQuit(groupId, currentUserId).map { entities ->
            entities.map { it.toDomain() }
        }
    }

    override suspend fun syncGroupMembers(groupId: Long): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = groupApi.getGroupMembers(groupId)
            val memberList = response.data
            if (response.isSuccess && memberList != null) {
                val entities = memberList.map { it.toEntity(groupId, ownerId) }
                groupDao.insertGroupMembers(entities)
                val count = groupDao.getGroupMemberCount(groupId, ownerId)
                groupDao.updateGroupMemberCount(groupId, ownerId, count)
                Result.Success(Unit)
            } else {
                Log.e(TAG, "[群成员同步] 失败: ${response.message}")
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Log.e(TAG, "[群成员同步] 异常: ${e.message}")
            Result.Error(e)
        }
    }

    override suspend fun inviteMembers(groupId: Long, userIds: List<Long>): Result<Unit> {
        return try {
            val response = groupApi.inviteMembers(
                InviteMembersRequest(groupId = groupId, friendIds = userIds)
            )
            if (response.isSuccess) {
                syncGroupMembers(groupId)
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun removeMembers(groupId: Long, userIds: List<Long>): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = groupApi.removeMembers(
                RemoveMembersRequest(groupId = groupId, userIds = userIds)
            )
            if (response.isSuccess) {
                userIds.forEach { userId ->
                    groupDao.deleteGroupMember(groupId, userId, ownerId)
                }
                val count = groupDao.getGroupMemberCount(groupId, ownerId)
                groupDao.updateGroupMemberCount(groupId, ownerId, count)
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun setManager(groupId: Long, userId: Long, isManager: Boolean): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = groupApi.setManager(groupId, userId, isManager)
            if (response.isSuccess) {
                groupDao.setMemberManager(groupId, userId, ownerId, isManager)
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun setMemberMute(groupId: Long, userId: Long, isMuted: Boolean): Result<Unit> {
        // PUT /group/members/muted
        // 使用批量 API，即使只有一个用户
        return setMembersMute(groupId, listOf(userId), isMuted)
    }
    
suspend fun setMembersMute(groupId: Long, userIds: List<Long>, isMuted: Boolean): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = groupApi.muteMembers(MuteMembersRequest(groupId, userIds, isMuted))
            if (response.isSuccess) {
                // 更新本地数据库
                userIds.forEach { userId ->
                    groupDao.setMemberMuted(groupId, userId, ownerId, isMuted)
                }
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun setAllMute(groupId: Long, isMuted: Boolean): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = groupApi.muteAll(MuteAllRequest(id = groupId, isMuted = isMuted))
            if (response.isSuccess) {
                groupDao.setGroupAllMuted(groupId, ownerId, isMuted)
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun setAllowInvite(groupId: Long, isAllow: Boolean): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = groupApi.setAllowInvite(AllowInviteRequest(groupId = groupId, isAllowInvite = isAllow))
            if (response.isSuccess) {
                groupDao.setGroupAllowInvite(groupId, ownerId, isAllow)
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun setAllowShareCard(groupId: Long, isAllow: Boolean): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = groupApi.setAllowShareCard(AllowShareCardRequest(groupId = groupId, isAllowShareCard = isAllow))
            if (response.isSuccess) {
                groupDao.setGroupAllowShareCard(groupId, ownerId, isAllow)
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun addManagers(groupId: Long, userIds: List<Long>): Result<Unit> {
        return try {
            val response = groupApi.addManagers(ManagerRequest(groupId = groupId, userIds = userIds))
            if (response.isSuccess) {
                // 刷新成员列表
                syncGroupMembers(groupId)
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun removeManagers(groupId: Long, userIds: List<Long>): Result<Unit> {
        val ownerId = currentUserId
        return try {
            val response = groupApi.removeManagers(ManagerRequest(groupId = groupId, userIds = userIds))
            if (response.isSuccess) {
                // 更新本地数据
                userIds.forEach { userId ->
                    groupDao.setMemberManager(groupId, userId, ownerId, false)
                }
                Result.Success(Unit)
            } else {
                Result.Error(Exception(response.message))
            }
        } catch (e: Exception) {
            Result.Error(e)
        }
    }

    override suspend fun setTop(groupId: Long, isTop: Boolean): Result<Unit> {
        val ownerId = currentUserId
        return try {
            // 1. 调用 API
            val response = groupApi.setTop(GroupTopRequest(groupId = groupId, isTop = isTop))
            if (!response.isSuccess) {
                return Result.Error(Exception(response.message))
            }
            
            // 2. 更新群聊状态
            groupDao.setTop(groupId, ownerId, isTop)
            
            // 3.
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
            chatDao.setTop(chatId, ownerId, isTop, System.currentTimeMillis())
            Result.Success(Unit)
        } catch (e: Exception) {
            Log.e(TAG, "[群聊置顶] 异常", e)
            Result.Error(e)
        }
    }

    override suspend fun setDnd(groupId: Long, isDnd: Boolean): Result<Unit> {
        val ownerId = currentUserId
        return try {
            // 1. 调用 API
            val response = groupApi.setDnd(GroupDndRequest(groupId = groupId, isDnd = isDnd))
            if (!response.isSuccess) {
                return Result.Error(Exception(response.message))
            }
            
            // 2. 更新群聊状态
            groupDao.setDnd(groupId, ownerId, isDnd)
            
            // 3.
            val chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
            chatDao.setDnd(chatId, ownerId, isDnd)
            Result.Success(Unit)
        } catch (e: Exception) {
            Log.e(TAG, "[群聊免打扰] 异常", e)
            Result.Error(e)
        }
    }
    
    override suspend fun setTopMessage(groupId: Long, messageId: Long): Result<Unit> {
        return try {
            // 调用 API
            val response = groupApi.setTopMessage(groupId, messageId)
            if (!response.isSuccess) {
                return Result.Error(Exception(response.message ?: "设置置顶消息失败"))
            }
            
            Result.Success(Unit)
        } catch (e: Exception) {
            Log.e(TAG, "[群置顶消息] 设置失败", e)
            Result.Error(e)
        }
    }
    
    /**
     /**
      /**
       /**
        /**
         /**
          * DELETE /group/removeTopMessage/{groupId}
          * 群主/管理员可用，会移除所有成员的置顶
          */
    override suspend fun removeTopMessage(groupId: Long): Result<Unit> {
        return try {
            val response = groupApi.removeTopMessage(groupId)
            if (!response.isSuccess) {
                return Result.Error(Exception(response.message ?: "移除置顶消息失败"))
            }
            
            Result.Success(Unit)
        } catch (e: Exception) {
            Log.e(TAG, "[群置顶消息] 移除失败", e)
            Result.Error(e)
        }
    }
    
    /**
     /**
      /**
       /**
        /**
         /**
          * DELETE /group/hideTopMessage/{groupId}
          * 普通成员使用，只隐藏自己看到的置顶
          */
    override suspend fun hideTopMessage(groupId: Long): Result<Unit> {
        return try {
            val response = groupApi.hideTopMessage(groupId)
            if (!response.isSuccess) {
                return Result.Error(Exception(response.message ?: "隐藏置顶消息失败"))
            }
            
            globalStateManager.notifyGroupTopMessageChanged(groupId, null)
            Result.Success(Unit)
        } catch (e: Exception) {
            Log.e(TAG, "[群置顶消息] 隐藏失败", e)
            Result.Error(e)
        }
    }
    
    override suspend fun clearAllData() {
        val ownerId = currentUserId
        groupDao.clearAllByOwner(ownerId)
    }

    override suspend fun upsertGroupFromPush(json: String): Result<Unit> {
        val ownerId = currentUserId
        if (ownerId == 0L) {
            return Result.Error(IllegalStateException("User not logged in"))
        }

        return try {
            val groupResponse = JsonUtils.fromJson<GroupResponse>(json)
                ?: return Result.Error(IllegalArgumentException("Invalid group json"))

            val entity = groupResponse.toEntity(ownerId)
            groupDao.insertGroup(entity)

            Result.Success(Unit)
        } catch (e: Exception) {
            Log.e(TAG, "[GROUP_NEW] upsertGroupFromPush failed: ${e.message}", e)
            Result.Error(e)
        }
    }

    override suspend fun clearChatHistory(groupId: Long): Result<Unit> {
        val ownerId = currentUserId
        val chatId = ChatEntity.createChatId(ChatEntity.TYPE_GROUP, groupId)
        
        return try {
            messageCacheManager.clearChat(chatId, ownerId)
            chatDao.updateLastContent(chatId, ownerId, "", 0L, System.currentTimeMillis())
            chatDao.resetUnreadCount(chatId, ownerId)
            globalStateManager.notifyRefreshChats()
            Result.Success(Unit)
        } catch (e: Exception) {
            Log.e(TAG, "[群聊记录] 清空失败", e)
            Result.Error(e)
        }
    }
}
