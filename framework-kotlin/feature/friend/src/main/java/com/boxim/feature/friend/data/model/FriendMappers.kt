package com.boxim.feature.friend.data.model

import com.boxim.core.database.entity.FriendEntity
import com.boxim.core.database.entity.FriendRequestEntity
import com.boxim.core.domain.model.Friend
import com.boxim.core.domain.model.FriendRequest
import com.boxim.core.network.model.friend.FriendRequestResponse
import com.boxim.core.network.model.friend.FriendResponse
import com.boxim.core.network.model.friend.SearchUserResponse

fun FriendResponse.toEntity(ownerId: Long): FriendEntity {
    return FriendEntity(
        id = id,
        ownerId = ownerId,
        nickName = displayName,
        headImage = headImageThumb ?: headImage,
        remarkNickName = remarkNickName,
        online = online,
        isDnd = isDnd ?: false,
        isTop = isTop,
        companyName = companyName,
        deleted = deleted
    )
}

fun FriendEntity.toDomain(): Friend {
    return Friend(
        id = id,
        nickName = nickName,
        headImage = headImage,
        remarkNickName = remarkNickName,
        online = online,
        isDnd = isDnd,
        isTop = isTop,
        companyName = companyName
    )
}

fun FriendRequestResponse.toEntity(ownerId: Long): FriendRequestEntity {
    return FriendRequestEntity(
        id = id ?: 0L,
        ownerId = ownerId,
        sendId = sendId ?: 0L,
        sendNickName = sendNickName ?: "",
        sendHeadImage = sendHeadImage,
        recvId = recvId ?: 0L,
        remark = message,
        status = status,
        createTime = createTime ?: System.currentTimeMillis()
    )
}

fun FriendRequestEntity.toDomain(): FriendRequest {
    return FriendRequest(
        id = id,
        senderId = sendId,
        senderNickName = sendNickName,
        senderHeadImage = sendHeadImage,
        receiverId = recvId,
        message = remark,
        status = status,
        requestTime = createTime
    )
}

fun SearchUserResponse.toFriend(): Friend {
    return Friend(
        id = id,
        nickName = nickName ?: userName ?: "未知用户",
        headImage = headImageThumb ?: headImage,
        remarkNickName = null,
        online = false,
        isDnd = false,
        isTop = false,
        companyName = companyName
    )
}
