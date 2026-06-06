package com.boxim.feature.chat.di

import android.content.Context
import com.boxim.core.common.manager.TokenManager
import com.boxim.core.common.state.AppStateManager
import com.boxim.core.common.state.GlobalStateManager
import com.boxim.core.common.state.MessageDispatcher
import com.boxim.core.common.state.MessageHandlerCoordinator
import com.boxim.core.database.cache.MessageCacheManager
import com.boxim.core.database.dao.ChatDao
import com.boxim.core.database.dao.FavoriteDao
import com.boxim.core.database.dao.DraftDao
import com.boxim.core.database.dao.MessageDao
import com.boxim.core.domain.repository.ChatRepository
import com.boxim.feature.chat.data.repository.ChatRepositoryImpl
import com.boxim.core.network.api.ChatApi
import com.boxim.core.network.api.FriendApi
import com.boxim.core.network.api.GroupApi
import com.boxim.core.network.api.MessageApi
import dagger.Module
import dagger.Provides
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton

/** 聊天模块依赖注入 */
@Module
@InstallIn(SingletonComponent::class)
object ChatModule {

    @Provides
    @Singleton
    fun provideChatRepository(
        @ApplicationContext appContext: Context,
        chatApi: ChatApi,
        messageApi: MessageApi,
        friendApi: FriendApi,
        groupApi: GroupApi,
        chatDao: ChatDao,
        messageDao: MessageDao,
        favoriteDao: FavoriteDao,
        draftDao: DraftDao,
        messageCacheManager: MessageCacheManager,
        tokenManager: TokenManager,
        messageDispatcher: MessageDispatcher,
        globalStateManager: GlobalStateManager,
        messageHandlerCoordinator: MessageHandlerCoordinator,
        appStateManager: AppStateManager,
        friendRepository: com.boxim.feature.friend.domain.repository.FriendRepository,
        groupRepository: com.boxim.feature.group.domain.repository.GroupRepository
    ): ChatRepository {
        return ChatRepositoryImpl(
            appContext = appContext,
            chatApi = chatApi,
            messageApi = messageApi,
            friendApi = friendApi,
            groupApi = groupApi,
            chatDao = chatDao,
            messageDao = messageDao,
            favoriteDao = favoriteDao,
            draftDao = draftDao,
            messageCacheManager = messageCacheManager,
            tokenManager = tokenManager,
            messageDispatcher = messageDispatcher,
            globalStateManager = globalStateManager,
            messageHandlerCoordinator = messageHandlerCoordinator,
            appStateManager = appStateManager,
            friendRepository = friendRepository,
            groupRepository = groupRepository
        )
    }
}
