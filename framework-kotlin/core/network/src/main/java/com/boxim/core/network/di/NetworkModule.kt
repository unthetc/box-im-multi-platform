package com.boxim.core.network.di

import com.boxim.core.common.manager.TokenManager
import com.boxim.core.common.state.GlobalStateManager
import com.boxim.core.network.BuildConfig
import com.boxim.core.network.api.AuthApi
import com.boxim.core.network.api.ChatApi
import com.boxim.core.network.api.ComplaintApi
import com.boxim.core.network.api.FileApi
import com.boxim.core.network.api.FriendApi
import com.boxim.core.network.api.GroupApi
import com.boxim.core.network.api.MessageApi
import com.boxim.core.network.api.RealNameAuthApi
import com.boxim.core.network.api.StickerApi
import com.boxim.core.network.api.SystemApi
import com.boxim.core.network.api.UserApi
import com.boxim.core.network.interceptor.ApiResponseInterceptor
import com.boxim.core.network.interceptor.AuthInterceptor
import com.boxim.core.network.interceptor.TokenAuthenticator
import com.squareup.moshi.Moshi
import com.squareup.moshi.kotlin.reflect.KotlinJsonAdapterFactory
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent
import okhttp3.OkHttpClient
import okhttp3.logging.HttpLoggingInterceptor
import retrofit2.Retrofit
import retrofit2.converter.moshi.MoshiConverterFactory
import java.util.concurrent.TimeUnit
import javax.inject.Singleton

/** 网络模块依赖注入 */
@Module
@InstallIn(SingletonComponent::class)
object NetworkModule {

    @Provides
    @Singleton
    fun provideMoshi(): Moshi {
        return Moshi.Builder()
            .add(KotlinJsonAdapterFactory())
            .build()
    }

    @Provides
    @Singleton
    fun provideLoggingInterceptor(): HttpLoggingInterceptor {
        return HttpLoggingInterceptor().apply {
            level = if (BuildConfig.DEBUG) {
                HttpLoggingInterceptor.Level.BODY
            } else {
                HttpLoggingInterceptor.Level.NONE
            }
        }
    }

    @Provides
    @Singleton
    fun provideAuthInterceptor(tokenManager: TokenManager): AuthInterceptor {
        return AuthInterceptor(tokenManager)
    }

    @Provides
    @Singleton
    fun provideApiResponseInterceptor(
        tokenManager: TokenManager,
        moshi: Moshi,
        globalStateManager: GlobalStateManager
    ): ApiResponseInterceptor {
        return ApiResponseInterceptor(tokenManager, moshi).apply {
            setForceLogoutCallback {
                globalStateManager.notifyForceLogout("登录信息已过期，请重新登录")
            }
        }
    }

    @Provides
    @Singleton
    fun provideOkHttpClient(
        authInterceptor: AuthInterceptor,
        apiResponseInterceptor: ApiResponseInterceptor,
        loggingInterceptor: HttpLoggingInterceptor,
        tokenAuthenticator: TokenAuthenticator
    ): OkHttpClient {
        return OkHttpClient.Builder()
            .addInterceptor(authInterceptor)
            .addInterceptor(loggingInterceptor)
            .addInterceptor(apiResponseInterceptor) // 处理 body.code=401


            .authenticator(tokenAuthenticator)
            .connectTimeout(15, TimeUnit.SECONDS)
            .readTimeout(15, TimeUnit.SECONDS)
            .writeTimeout(15, TimeUnit.SECONDS)
            .build()
    }

    @Provides
    @Singleton
    fun provideAuthApi(retrofit: Retrofit): AuthApi {
        return retrofit.create(AuthApi::class.java)
    }

    @Provides
    @Singleton
    fun provideRetrofit(
        okHttpClient: OkHttpClient,
        moshi: Moshi
    ): Retrofit {
        return Retrofit.Builder()
            .baseUrl(BuildConfig.BASE_URL)
            .client(okHttpClient)
            .addConverterFactory(MoshiConverterFactory.create(moshi))
            .build()
    }

    @Provides
    @Singleton
    fun provideFileApi(retrofit: Retrofit): FileApi {
        return retrofit.create(FileApi::class.java)
    }

    @Provides
    @Singleton
    fun provideUserApi(retrofit: Retrofit): UserApi {
        return retrofit.create(UserApi::class.java)
    }

    @Provides
    @Singleton
    fun provideRealNameAuthApi(retrofit: Retrofit): RealNameAuthApi {
        return retrofit.create(RealNameAuthApi::class.java)
    }
    
    @Provides
    @Singleton
    fun provideSystemApi(retrofit: Retrofit): SystemApi {
        return retrofit.create(SystemApi::class.java)
    }
    
    @Provides
    @Singleton
    fun provideStickerApi(retrofit: Retrofit): StickerApi {
        return retrofit.create(StickerApi::class.java)
    }
    
    @Provides
    @Singleton
    fun provideComplaintApi(retrofit: Retrofit): ComplaintApi {
        return retrofit.create(ComplaintApi::class.java)
    }

    @Provides
    @Singleton
    fun provideFriendApi(retrofit: Retrofit): FriendApi {
        return retrofit.create(FriendApi::class.java)
    }

    @Provides
    @Singleton
    fun provideGroupApi(retrofit: Retrofit): GroupApi {
        return retrofit.create(GroupApi::class.java)
    }

    @Provides
    @Singleton
    fun provideChatApi(retrofit: Retrofit): ChatApi {
        return retrofit.create(ChatApi::class.java)
    }

    @Provides
    @Singleton
    fun provideMessageApi(retrofit: Retrofit): MessageApi {
        return retrofit.create(MessageApi::class.java)
    }
}

