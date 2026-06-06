package com.boxim.feature.group.data.model

import com.boxim.core.database.entity.GroupEntity
import com.boxim.core.database.entity.GroupMemberEntity
import com.boxim.core.domain.model.Group
import com.boxim.core.domain.model.GroupMember
import com.boxim.core.domain.model.Message
import com.boxim.core.domain.model.MessageStatus
import com.boxim.core.network.model.group.GroupMemberResponse
import com.boxim.core.network.model.group.GroupResponse
import com.boxim.core.network.model.group.GroupTopMessageResponse

fun GroupTopMessageResponse.effectiveId(): Long? = id ?: messageId

fun GroupTopMessageResponse.toDomainMessage(chatId: String, currentUserId: Long): Message? {
    val realId = effectiveId() ?: return null
    val realType = type ?: return null
    val realContent = content ?: return null
    val realSendId = sendId ?: 0L
    val realSendTime = sendTime ?: 0L
    val messageStatus = MessageStatus.fromValue(status ?: 0)
    return Message(
        id = realId,
        chatId = chatId,
        sendId = realSendId,
        recvId = recvId,
        groupId = groupId,
        type = realType,
        content = realContent,
        sendTime = realSendTime,
        status = messageStatus,
        selfSend = realSendId == currentUserId,
        receipt = receipt ?: false,
        readedCount = readedCount ?: 0,
        senderName = sendNickName,
        senderAvatar = sendHeadImage
    )
}

fun GroupResponse.toEntity(currentUserId: Long): GroupEntity {
    return GroupEntity(
        id = id,
        ownerId = currentUserId,
        name = name,
        headImage = headImage,
        headImageThumb = headImageThumb,
        creatorId = ownerId ?: 0L,
        notice = notice,
        remarkGroupName = remarkGroupName,
        isDnd = isDnd ?: false,
        isTop = isTop ?: false,
        isMuted = isMuted ?: false,
        isAllMuted = isAllMuted ?: false,
        isAllowInvite = isAllowInvite ?: true,
        isAllowShareCard = isAllowShareCard ?: true,
        quit = quit ?: false,
        dissolve = dissolve ?: false,
        isBanned = isBanned ?: false,
        reason = reason,
        memberCount = memberCount
    )
}

fun GroupEntity.toDomain(): Group {
    return Group(
        id = id,
        name = name,
        headImage = headImage,
        headImageThumb = headImageThumb,
        ownerId = creatorId,
        notice = notice,
        remarkGroupName = remarkGroupName,
        isDnd = isDnd,
        isTop = isTop,
        isMuted = isMuted,
        isAllMuted = isAllMuted,
        isAllowInvite = isAllowInvite,
        isAllowShareCard = isAllowShareCard,
        quit = quit,
        dissolve = dissolve,
        isBanned = isBanned,
        reason = reason,
        memberCount = memberCount
    )
}

fun GroupMemberResponse.toEntity(groupId: Long, currentUserId: Long): GroupMemberEntity {
    return GroupMemberEntity(
        groupId = groupId,
        userId = userId,
        ownerId = currentUserId,
        nickName = showNickName ?: nickName ?: "",
        headImage = headImageThumb ?: headImage,
        remarkNickName = remarkNickName,
        isManager = isManager,
        isMuted = isMuted,
        online = online,
        quit = quit
    )
}

fun GroupMemberEntity.toDomain(): GroupMember {
    return GroupMember(
        groupId = groupId,
        userId = userId,
        nickName = nickName,
        headImage = headImage,
        remarkNickName = remarkNickName,
        isManager = isManager,
        isMuted = isMuted,
        online = online,
        quit = quit
    )
}
