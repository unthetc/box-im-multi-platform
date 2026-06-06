package com.boxim.core.database

import androidx.room.Database
import androidx.room.RoomDatabase
import androidx.room.TypeConverters
import com.boxim.core.database.converter.Converters
import com.boxim.core.database.dao.ChatDao
import com.boxim.core.database.dao.DraftDao
import com.boxim.core.database.dao.FriendDao
import com.boxim.core.database.dao.FriendRequestDao
import com.boxim.core.database.dao.GroupDao
import com.boxim.core.database.dao.FavoriteDao
import com.boxim.core.database.dao.MessageDao
import com.boxim.core.database.entity.ChatEntity
import com.boxim.core.database.entity.DraftEntity
import com.boxim.core.database.entity.FavoriteEntity
import com.boxim.core.database.entity.FriendEntity
import com.boxim.core.database.entity.FriendRequestEntity
import com.boxim.core.database.entity.GroupEntity
import com.boxim.core.database.entity.GroupMemberEntity
import com.boxim.core.database.entity.MessageEntity

@Database(
    entities = [
        ChatEntity::class,
        FavoriteEntity::class,
        MessageEntity::class,
        DraftEntity::class,
        FriendEntity::class,
        FriendRequestEntity::class,
        GroupEntity::class,
        GroupMemberEntity::class
    ],
    version = 11, // 新增 FavoriteEntity

    exportSchema = true
)
@TypeConverters(Converters::class)
abstract class BoxImDatabase : RoomDatabase() {

    abstract fun chatDao(): ChatDao
    abstract fun favoriteDao(): FavoriteDao
    abstract fun messageDao(): MessageDao
    abstract fun draftDao(): DraftDao
    abstract fun friendDao(): FriendDao
    abstract fun friendRequestDao(): FriendRequestDao
    abstract fun groupDao(): GroupDao

    companion object {
        const val DATABASE_NAME = "boxim.db"
    }
}

