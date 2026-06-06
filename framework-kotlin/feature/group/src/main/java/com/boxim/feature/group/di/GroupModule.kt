package com.boxim.feature.group.di

import com.boxim.core.common.manager.TokenManager
import com.boxim.core.common.state.AppStateManager
import com.boxim.core.common.state.GlobalStateManager
import com.boxim.core.database.cache.MessageCacheManager
import com.boxim.core.database.dao.ChatDao
import com.boxim.core.database.dao.GroupDao
import com.boxim.core.database.dao.MessageDao
import com.boxim.feature.group.data.repository.GroupRepositoryImpl
import com.boxim.feature.group.domain.repository.GroupRepository
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton

/** 群组模块依赖注入 */
@Module
@InstallIn(SingletonComponent::class)
object GroupModule {

    @Provides
    @Singleton
    fun provideGroupRepository(
        groupApi: com.boxim.core.network.api.GroupApi,
        groupDao: GroupDao,
        chatDao: ChatDao,
        messageDao: MessageDao,
        messageCacheManager: MessageCacheManager,
        tokenManager: TokenManager,
        globalStateManager: GlobalStateManager,
        appStateManager: AppStateManager
    ): GroupRepository {
        return GroupRepositoryImpl(
            groupApi, 
            groupDao, 
            chatDao, 
            messageDao, 
            messageCacheManager, 
            tokenManager,
            globalStateManager,
            appStateManager
        )
    }
}
