package com.boxim.feature.group.domain.repository

import com.boxim.core.common.result.Result
import com.boxim.core.domain.model.Group
import com.boxim.core.domain.model.GroupMember
import com.boxim.core.domain.model.Message
import com.boxim.core.network.model.common.BizTokenDto
import kotlinx.coroutines.flow.Flow

/** 群组仓库接口 */
interface GroupRepository {

    fun observeGroups(): Flow<List<Group>>

    suspend fun getGroups(): Result<List<Group>>

    suspend fun syncGroups(): Result<Unit>

    suspend fun getGroupById(groupId: Long): Result<Group?>

    suspend fun getGroupInfoFromApi(groupId: Long): Result<GroupTopMessagePayload>

    suspend fun refreshGroupInfo(groupId: Long): Result<Unit>

    suspend fun createGroup(
        name: String,
        headImage: String? = null,
        headImageThumb: String? = null,
        ownerId: Long? = null
    ): Result<Long>

    /**
     * 更新群信息
     * @param headImage 群头像原图 URL
     * @param headImageThumb 群头像缩略图 URL
     */
    suspend fun updateGroup(
        groupId: Long,
        name: String?,
        notice: String?,
        headImage: String? = null,
        headImageThumb: String? = null,
        remarkGroupName: String? = null,
        remarkNickName: String? = null
    ): Result<Unit>

    suspend fun updateRemark(groupId: Long, remark: String?): Result<Unit>

    suspend fun dismissGroup(groupId: Long): Result<Unit>

    suspend fun quitGroup(groupId: Long): Result<Unit>

    suspend fun joinGroup(groupId: Long): Result<Unit>

    suspend fun joinGroup(groupId: Long, token: BizTokenDto): Result<Unit>

    suspend fun generateGroupQrcodeToken(groupId: Long): Result<BizTokenDto>

    suspend fun generateGroupCardToken(groupId: Long): Result<BizTokenDto>

    fun observeGroupMembers(groupId: Long): Flow<List<GroupMember>>

    fun observeGroupMembersIncludingQuit(groupId: Long): Flow<List<GroupMember>>

    suspend fun syncGroupMembers(groupId: Long): Result<Unit>

    suspend fun inviteMembers(groupId: Long, userIds: List<Long>): Result<Unit>

    suspend fun removeMembers(groupId: Long, userIds: List<Long>): Result<Unit>

    suspend fun setManager(groupId: Long, userId: Long, isManager: Boolean): Result<Unit>

    suspend fun setMemberMute(groupId: Long, userId: Long, isMuted: Boolean): Result<Unit>

    suspend fun setAllMute(groupId: Long, isMuted: Boolean): Result<Unit>

    suspend fun setAllowInvite(groupId: Long, isAllow: Boolean): Result<Unit>

    suspend fun setAllowShareCard(groupId: Long, isAllow: Boolean): Result<Unit>

    suspend fun addManagers(groupId: Long, userIds: List<Long>): Result<Unit>

    suspend fun removeManagers(groupId: Long, userIds: List<Long>): Result<Unit>

    suspend fun setTop(groupId: Long, isTop: Boolean): Result<Unit>

    suspend fun setDnd(groupId: Long, isDnd: Boolean): Result<Unit>

    suspend fun setTopMessage(groupId: Long, messageId: Long): Result<Unit>

    suspend fun removeTopMessage(groupId: Long): Result<Unit>

    suspend fun hideTopMessage(groupId: Long): Result<Unit>

    suspend fun clearAllData()

    suspend fun upsertGroupFromPush(json: String): Result<Unit>

    suspend fun clearChatHistory(groupId: Long): Result<Unit>
}

data class GroupTopMessagePayload(
    val messageId: Long? = null,
    val message: Message? = null
)
