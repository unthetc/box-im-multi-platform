package com.boxim.core.common.di

import android.content.Context
import com.boxim.core.common.manager.TokenManager
import com.boxim.core.common.state.AppStateManager
import com.boxim.core.common.state.GlobalStateManager
import com.boxim.core.common.state.MessageDispatcher
import com.boxim.core.common.state.MessageHandlerCoordinator
import com.squareup.moshi.Moshi
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton
import com.boxim.core.common.coroutine.loggingCoroutineExceptionHandler
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob

/** 公共模块依赖注入 */
@Module
@InstallIn(SingletonComponent::class)
object CommonModule {

    @Provides
    @Singleton
    @ApplicationScope
    fun provideApplicationCoroutineScope(): CoroutineScope =
        CoroutineScope(
            SupervisorJob() +
                Dispatchers.IO +
                loggingCoroutineExceptionHandler("ApplicationScope"),
        )

    @Provides
    @Singleton
    fun provideGlobalStateManager(
        @ApplicationContext context: Context
    ): GlobalStateManager {
        return GlobalStateManager(context)
    }

    @Provides
    @Singleton
    fun provideMessageDispatcher(
        moshi: Moshi,
        globalStateManager: GlobalStateManager
    ): MessageDispatcher {
        return MessageDispatcher(moshi, globalStateManager)
    }

    @Provides
    @Singleton
    fun provideMessageHandlerCoordinator(
        messageDispatcher: MessageDispatcher,
        globalStateManager: GlobalStateManager
    ): MessageHandlerCoordinator {
        return MessageHandlerCoordinator(messageDispatcher, globalStateManager)
    }

    @Provides
    @Singleton
    fun provideAppStateManager(
        @ApplicationContext context: Context,
        globalStateManager: GlobalStateManager,
        messageDispatcher: MessageDispatcher,
        messageHandlerCoordinator: MessageHandlerCoordinator,
        tokenManager: TokenManager
    ): AppStateManager {
        return AppStateManager(
            context,
            globalStateManager,
            messageDispatcher,
            messageHandlerCoordinator,
            tokenManager
        )
    }
}

