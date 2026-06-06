package com.boxim.core.database.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Transaction
import androidx.room.Update
import com.boxim.core.database.entity.GroupEntity
import com.boxim.core.database.entity.GroupMemberEntity
import kotlinx.coroutines.flow.Flow

@Dao
interface GroupDao {


@Query("SELECT * FROM groups WHERE ownerId = :ownerId AND quit = 0 ORDER BY name ASC")
    fun observeAllGroups(ownerId: Long): Flow<List<GroupEntity>>

@Query("SELECT * FROM groups WHERE ownerId = :ownerId AND quit = 0 ORDER BY name ASC")
    suspend fun getAllGroups(ownerId: Long): List<GroupEntity>

@Query("SELECT * FROM groups WHERE id = :groupId AND ownerId = :ownerId")
    suspend fun getGroupById(groupId: Long, ownerId: Long): GroupEntity?

@Query("SELECT * FROM groups WHERE id = :groupId AND ownerId = :ownerId")
    fun observeGroupById(groupId: Long, ownerId: Long): Flow<GroupEntity?>

@Query("""
        SELECT * FROM groups 
        WHERE ownerId = :ownerId
          AND quit = 0 
          AND (name LIKE '%' || :keyword || '%' 
               OR remarkGroupName LIKE '%' || :keyword || '%')
        ORDER BY name ASC
    """)
    suspend fun searchGroups(ownerId: Long, keyword: String): List<GroupEntity>

@Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertGroup(group: GroupEntity)

@Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertGroups(groups: List<GroupEntity>)

    suspend fun updateGroup(group: GroupEntity)

@Query("UPDATE groups SET memberCount = :count WHERE id = :groupId AND ownerId = :ownerId")
    suspend fun updateGroupMemberCount(groupId: Long, ownerId: Long, count: Int)

@Query("UPDATE groups SET remarkGroupName = :remark WHERE id = :groupId AND ownerId = :ownerId")
    suspend fun updateRemark(groupId: Long, ownerId: Long, remark: String?)

@Query("UPDATE groups SET isTop = :isTop WHERE id = :groupId AND ownerId = :ownerId")
    suspend fun setTop(groupId: Long, ownerId: Long, isTop: Boolean)

@Query("UPDATE groups SET isDnd = :isDnd WHERE id = :groupId AND ownerId = :ownerId")
    suspend fun setDnd(groupId: Long, ownerId: Long, isDnd: Boolean)

@Query("UPDATE groups SET quit = 1 WHERE id = :groupId AND ownerId = :ownerId")
    suspend fun quitGroup(groupId: Long, ownerId: Long)

@Query("DELETE FROM groups WHERE id = :groupId AND ownerId = :ownerId")
    suspend fun deleteGroup(groupId: Long, ownerId: Long)


@Query("SELECT * FROM group_members WHERE groupId = :groupId AND ownerId = :ownerId AND quit = 0 ORDER BY isManager DESC, nickName ASC")
    suspend fun getGroupMembers(groupId: Long, ownerId: Long): List<GroupMemberEntity>

@Query("SELECT * FROM group_members WHERE groupId = :groupId AND ownerId = :ownerId AND quit = 0 ORDER BY isManager DESC, nickName ASC")
    fun observeGroupMembers(groupId: Long, ownerId: Long): Flow<List<GroupMemberEntity>>

@Query("SELECT * FROM group_members WHERE groupId = :groupId AND ownerId = :ownerId ORDER BY isManager DESC, nickName ASC")
    fun observeGroupMembersIncludingQuit(groupId: Long, ownerId: Long): Flow<List<GroupMemberEntity>>

@Query("SELECT * FROM group_members WHERE groupId = :groupId AND ownerId = :ownerId ORDER BY isManager DESC, nickName ASC")
    suspend fun getGroupMembersIncludingQuit(groupId: Long, ownerId: Long): List<GroupMemberEntity>

@Query("SELECT * FROM group_members WHERE groupId = :groupId AND userId = :userId AND ownerId = :ownerId")
    suspend fun getGroupMember(groupId: Long, userId: Long, ownerId: Long): GroupMemberEntity?

@Query("SELECT COUNT(*) FROM group_members WHERE groupId = :groupId AND ownerId = :ownerId AND quit = 0")
    suspend fun getGroupMemberCount(groupId: Long, ownerId: Long): Int

@Query("""
        SELECT * FROM group_members 
        WHERE groupId = :groupId 
          AND ownerId = :ownerId
          AND quit = 0 
          AND (nickName LIKE '%' || :keyword || '%' 
               OR remarkNickName LIKE '%' || :keyword || '%')
        ORDER BY isManager DESC, nickName ASC
    """)
    suspend fun searchGroupMembers(groupId: Long, ownerId: Long, keyword: String): List<GroupMemberEntity>

@Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertGroupMember(member: GroupMemberEntity)

@Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertGroupMembers(members: List<GroupMemberEntity>)

    suspend fun updateGroupMember(member: GroupMemberEntity)

@Query("DELETE FROM group_members WHERE groupId = :groupId AND userId = :userId AND ownerId = :ownerId")
    suspend fun deleteGroupMember(groupId: Long, userId: Long, ownerId: Long)

@Query("DELETE FROM group_members WHERE groupId = :groupId AND ownerId = :ownerId")
    suspend fun deleteAllGroupMembers(groupId: Long, ownerId: Long)

@Query("UPDATE group_members SET isManager = :isManager WHERE groupId = :groupId AND userId = :userId AND ownerId = :ownerId")
    suspend fun setMemberManager(groupId: Long, userId: Long, ownerId: Long, isManager: Boolean)

@Query("UPDATE group_members SET isMuted = :isMuted WHERE groupId = :groupId AND userId = :userId AND ownerId = :ownerId")
    suspend fun setMemberMuted(groupId: Long, userId: Long, ownerId: Long, isMuted: Boolean)

@Query("UPDATE groups SET isAllMuted = :isAllMuted WHERE id = :groupId AND ownerId = :ownerId")
    suspend fun setGroupAllMuted(groupId: Long, ownerId: Long, isAllMuted: Boolean)

@Query("UPDATE groups SET isAllowInvite = :isAllowInvite WHERE id = :groupId AND ownerId = :ownerId")
    suspend fun setGroupAllowInvite(groupId: Long, ownerId: Long, isAllowInvite: Boolean)

@Query("UPDATE groups SET isAllowShareCard = :isAllowShareCard WHERE id = :groupId AND ownerId = :ownerId")
    suspend fun setGroupAllowShareCard(groupId: Long, ownerId: Long, isAllowShareCard: Boolean)

@Query("DELETE FROM groups WHERE ownerId = :ownerId")
    suspend fun clearAllGroupsByOwner(ownerId: Long)

@Query("DELETE FROM group_members WHERE ownerId = :ownerId")
    suspend fun clearAllMembersByOwner(ownerId: Long)

    suspend fun clearAllByOwner(ownerId: Long) {
        clearAllGroupsByOwner(ownerId)
        clearAllMembersByOwner(ownerId)
    }

@Query("DELETE FROM groups")
    suspend fun clearAllGroups()

@Query("DELETE FROM group_members")
    suspend fun clearAllMembers()

    suspend fun clearAll() {
        clearAllGroups()
        clearAllMembers()
    }
}
