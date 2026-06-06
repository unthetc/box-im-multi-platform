package com.boxim.core.database.di

import android.content.Context
import androidx.room.Room
import androidx.room.migration.Migration
import androidx.sqlite.db.SupportSQLiteDatabase
import com.boxim.core.database.BoxImDatabase
import com.boxim.core.database.dao.ChatDao
import com.boxim.core.database.dao.DraftDao
import com.boxim.core.database.dao.FavoriteDao
import com.boxim.core.database.dao.FriendDao
import com.boxim.core.database.dao.FriendRequestDao
import com.boxim.core.database.dao.GroupDao
import com.boxim.core.database.dao.MessageDao
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton

/** 数据库模块依赖注入 */
@Module
@InstallIn(SingletonComponent::class)
object DatabaseModule {

    private val MIGRATION_8_9 = object : Migration(8, 9) {
        override fun migrate(db: SupportSQLiteDatabase) {
            db.execSQL("ALTER TABLE groups ADD COLUMN memberCount INTEGER NOT NULL DEFAULT 0")
        }
    }

    private val MIGRATION_9_10 = object : Migration(9, 10) {
        override fun migrate(db: SupportSQLiteDatabase) {
            db.execSQL(
                """
                CREATE TABLE IF NOT EXISTS drafts (
                    chatId TEXT NOT NULL,
                    ownerId INTEGER NOT NULL,
                    content TEXT NOT NULL,
                    updateTime INTEGER NOT NULL,
                    PRIMARY KEY(chatId, ownerId)
                )
                """.trimIndent()
            )
            db.execSQL("CREATE INDEX IF NOT EXISTS index_drafts_ownerId ON drafts(ownerId)")
            db.execSQL("CREATE INDEX IF NOT EXISTS index_drafts_ownerId_updateTime ON drafts(ownerId, updateTime)")
        }
    }

    private val MIGRATION_10_11 = object : Migration(10, 11) {
        override fun migrate(db: SupportSQLiteDatabase) {
            db.execSQL(
                """
                CREATE TABLE IF NOT EXISTS favorites (
                    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
                    ownerId INTEGER NOT NULL,
                    chatId TEXT NOT NULL,
                    messageId INTEGER NOT NULL,
                    sourceMessageType INTEGER NOT NULL,
                    preview TEXT NOT NULL,
                    messageContent TEXT NOT NULL,
                    localPath TEXT,
                    sendId INTEGER NOT NULL,
                    sendTime INTEGER NOT NULL,
                    status INTEGER NOT NULL,
                    createdAt INTEGER NOT NULL
                )
                """.trimIndent()
            )
            db.execSQL("CREATE INDEX IF NOT EXISTS index_favorites_ownerId ON favorites(ownerId)")
            db.execSQL("CREATE UNIQUE INDEX IF NOT EXISTS index_favorites_ownerId_chatId_messageId ON favorites(ownerId, chatId, messageId)")
            db.execSQL("CREATE INDEX IF NOT EXISTS index_favorites_ownerId_createdAt ON favorites(ownerId, createdAt)")
        }
    }

    @Provides
    @Singleton
    fun provideDatabase(@ApplicationContext context: Context): BoxImDatabase {
        return Room.databaseBuilder(
            context,
            BoxImDatabase::class.java,
            BoxImDatabase.DATABASE_NAME
        )
            .addMigrations(MIGRATION_8_9, MIGRATION_9_10, MIGRATION_10_11)
            .fallbackToDestructiveMigration()
            .build()
    }

    @Provides
    @Singleton
    fun provideChatDao(database: BoxImDatabase): ChatDao {
        return database.chatDao()
    }

    @Provides
    @Singleton
    fun provideFavoriteDao(database: BoxImDatabase): FavoriteDao {
        return database.favoriteDao()
    }

    @Provides
    @Singleton
    fun provideMessageDao(database: BoxImDatabase): MessageDao {
        return database.messageDao()
    }

    @Provides
    @Singleton
    fun provideDraftDao(database: BoxImDatabase): DraftDao {
        return database.draftDao()
    }

    @Provides
    @Singleton
    fun provideFriendDao(database: BoxImDatabase): FriendDao {
        return database.friendDao()
    }

    @Provides
    @Singleton
    fun provideGroupDao(database: BoxImDatabase): GroupDao {
        return database.groupDao()
    }

    @Provides
    @Singleton
    fun provideFriendRequestDao(database: BoxImDatabase): FriendRequestDao {
        return database.friendRequestDao()
    }
}

