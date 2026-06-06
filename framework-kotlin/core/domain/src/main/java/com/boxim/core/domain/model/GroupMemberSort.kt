package com.boxim.core.domain.model

fun List<GroupMember>.sortedByGroupRole(groupOwnerId: Long): List<GroupMember> {
    return sortedWith { a, b ->
        fun tier(m: GroupMember): Int = when {
            m.userId == groupOwnerId -> 0
            m.isManager -> 1
            else -> 2
        }
        val t = tier(a).compareTo(tier(b))
        if (t != 0) return@sortedWith t
        val nameCmp = a.showName.compareTo(b.showName, ignoreCase = true)
        if (nameCmp != 0) return@sortedWith nameCmp
        a.userId.compareTo(b.userId)
    }
}
