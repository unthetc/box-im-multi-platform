package com.boxim.feature.friend.di

import com.boxim.core.common.manager.TokenManager
import com.boxim.core.common.state.AppStateManager
import com.boxim.core.database.dao.ChatDao
import com.boxim.core.database.dao.FriendDao
import com.boxim.core.database.dao.FriendRequestDao
import com.boxim.feature.friend.data.repository.FriendRepositoryImpl
import com.boxim.feature.friend.domain.repository.FriendRepository
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton

/** 好友模块依赖注入 */
@Module
@InstallIn(SingletonComponent::class)
object FriendModule {

    @Provides
    @Singleton
    fun provideFriendRepository(
        friendApi: com.boxim.core.network.api.FriendApi,
        friendDao: FriendDao,
        friendRequestDao: FriendRequestDao,
        chatDao: ChatDao,
        tokenManager: TokenManager,
        appStateManager: AppStateManager
    ): FriendRepository {
        return FriendRepositoryImpl(friendApi, friendDao, friendRequestDao, chatDao, tokenManager, appStateManager)
    }
}
