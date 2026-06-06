package com.boxim.core.common.manager

import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.runBlocking
import javax.inject.Inject
import javax.inject.Singleton

private val Context.dataStore: DataStore<Preferences> by preferencesDataStore(name = "token_prefs")

/**
 /**
  /**
   /**
    /**
     /**
      * 负责 Token 的存储、读取、刷新
      * 以及用户凭据的安全存储
      * userStore 设计：内存缓存 + 持久化存储
      */
class TokenManager @Inject constructor(
    @ApplicationContext private val context: Context
) {
    companion object {
        private const val TAG = "TokenManager"
        
        private val KEY_ACCESS_TOKEN = stringPreferencesKey("access_token")
        private val KEY_REFRESH_TOKEN = stringPreferencesKey("refresh_token")
        private val KEY_ACCESS_TOKEN_EXPIRE = longPreferencesKey("access_token_expire")
        private val KEY_USER_ID = longPreferencesKey("user_id")
        private val KEY_USER_NAME = stringPreferencesKey("user_name")
        private val KEY_NICK_NAME = stringPreferencesKey("nick_name")
        private val KEY_HEAD_IMAGE = stringPreferencesKey("head_image")
        
        // 加密存储的 Key
        private const val KEY_STORED_USER_NAME = "stored_user_name"
        private const val KEY_STORED_PASSWORD = "stored_password"
        private const val KEY_REMEMBER_PASSWORD = "remember_password"
    }
    
    // ============ 内存缓存 ============
    // 内存缓存确保，避免 DataStore 异步读取延迟
    @Volatile private var _cachedUserId: Long? = null
    @Volatile private var _cachedUserName: String? = null
    @Volatile private var _cachedNickName: String? = null
    @Volatile private var _cachedHeadImage: String? = null
    @Volatile private var _cachedAccessToken: String? = null

    private val encryptedPrefs: SharedPreferences by lazy {
        val masterKey = MasterKey.Builder(context)
            .setKeyScheme(MasterKey.KeyScheme.AES256_GCM)
            .build()
        
        EncryptedSharedPreferences.create(
            context,
            "boxim_secure_prefs",
            masterKey,
            EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
            EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM
        )
    }

    // ============ Token 相关 ============

val accessToken: String?
        get() = _cachedAccessToken ?: runBlocking {
            context.dataStore.data.map { it[KEY_ACCESS_TOKEN] }.first()?.also { _cachedAccessToken = it }
        }

val refreshToken: String?
        get() = runBlocking {
            context.dataStore.data.map { it[KEY_REFRESH_TOKEN] }.first()
        }

    val userId: Long?
        get() = _cachedUserId ?: runBlocking {
            context.dataStore.data.map { it[KEY_USER_ID] }.first()?.also { _cachedUserId = it }
        }

val userName: String?
        get() = _cachedUserName ?: runBlocking {
            context.dataStore.data.map { it[KEY_USER_NAME] }.first()?.also { _cachedUserName = it }
        }

val nickName: String?
        get() = _cachedNickName ?: runBlocking {
            context.dataStore.data.map { it[KEY_NICK_NAME] }.first()?.also { _cachedNickName = it }
        }

val headImage: String?
        get() = _cachedHeadImage ?: runBlocking {
            context.dataStore.data.map { it[KEY_HEAD_IMAGE] }.first()?.also { _cachedHeadImage = it }
        }

val isLoggedIn: Boolean
        get() = !accessToken.isNullOrEmpty()

val isTokenExpired: Boolean
        get() = runBlocking {
            val expire = context.dataStore.data.map { it[KEY_ACCESS_TOKEN_EXPIRE] }.first() ?: 0
            System.currentTimeMillis() > expire
        }

val userInfoFlow: Flow<UserInfo>
        get() = context.dataStore.data.map { prefs ->
            UserInfo(
                userId = prefs[KEY_USER_ID],
                userName = prefs[KEY_USER_NAME],
                nickName = prefs[KEY_NICK_NAME],
                headImage = prefs[KEY_HEAD_IMAGE]
            )
        }

data class UserInfo(
        val userId: Long?,
        val userName: String?,
        val nickName: String?,
        val headImage: String?
    )
    
    suspend fun initCache() {
        val prefs = context.dataStore.data.first()
        _cachedUserId = prefs[KEY_USER_ID]
        _cachedUserName = prefs[KEY_USER_NAME]
        _cachedNickName = prefs[KEY_NICK_NAME]
        _cachedHeadImage = prefs[KEY_HEAD_IMAGE]
        _cachedAccessToken = prefs[KEY_ACCESS_TOKEN]
    }

suspend fun saveTokens(
        accessToken: String,
        refreshToken: String,
        accessTokenExpiresIn: Long
    ) {
        // 立即更新缓存
        _cachedAccessToken = accessToken
        
        // 持久化到 DataStore
        val expireTime = System.currentTimeMillis() + accessTokenExpiresIn * 1000
        context.dataStore.edit { prefs ->
            prefs[KEY_ACCESS_TOKEN] = accessToken
            prefs[KEY_REFRESH_TOKEN] = refreshToken
            prefs[KEY_ACCESS_TOKEN_EXPIRE] = expireTime
        }
    }

    suspend fun saveUserInfo(
        userId: Long,
        userName: String,
        nickName: String,
        headImage: String?
    ) {
        // 立即更新缓存
        _cachedUserId = userId
        _cachedUserName = userName
        _cachedNickName = nickName
        _cachedHeadImage = headImage
        
        // 持久化到 DataStore
        context.dataStore.edit { prefs ->
            prefs[KEY_USER_ID] = userId
            prefs[KEY_USER_NAME] = userName
            prefs[KEY_NICK_NAME] = nickName
            headImage?.let { prefs[KEY_HEAD_IMAGE] = it }
        }
    }

suspend fun saveLoginInfo(
        accessToken: String,
        refreshToken: String,
        accessTokenExpiresIn: Long,
        userId: Long,
        userName: String,
        nickName: String,
        headImage: String?
    ) {
        saveTokens(accessToken, refreshToken, accessTokenExpiresIn)
        saveUserInfo(userId, userName, nickName, headImage)
    }

suspend fun clearTokens() {
        // 清除缓存
        _cachedUserId = null
        _cachedUserName = null
        _cachedNickName = null
        _cachedHeadImage = null
        _cachedAccessToken = null
        
        // 清除持久化
        context.dataStore.edit { prefs ->
            prefs.remove(KEY_ACCESS_TOKEN)
            prefs.remove(KEY_REFRESH_TOKEN)
            prefs.remove(KEY_ACCESS_TOKEN_EXPIRE)
            prefs.remove(KEY_USER_ID)
            prefs.remove(KEY_USER_NAME)
            prefs.remove(KEY_NICK_NAME)
            prefs.remove(KEY_HEAD_IMAGE)
        }
    }

suspend fun clearAll() {
        clearTokens()
        clearCredentials()
    }

    // ============ 密码安全存储 ============

    fun saveCredentials(userName: String, password: String) {
        try {
            Log.d(TAG, "[记住密码] 保存凭据: userName=$userName")
            encryptedPrefs.edit()
                .putString(KEY_STORED_USER_NAME, userName)
                .putString(KEY_STORED_PASSWORD, password)
                .putBoolean(KEY_REMEMBER_PASSWORD, true)
                .commit() // 使用 commit，确保立即生效


            Log.d(TAG, "[记住密码] 凭据保存成功")
        } catch (e: Exception) {
            Log.e(TAG, "[记住密码] 保存凭据失败", e)
        }
    }

    fun getStoredCredentials(): StoredCredentials? {
        return try {
            val userName = encryptedPrefs.getString(KEY_STORED_USER_NAME, null)
            val password = encryptedPrefs.getString(KEY_STORED_PASSWORD, null)
            val rememberPassword = encryptedPrefs.getBoolean(KEY_REMEMBER_PASSWORD, false)
            
            Log.d(TAG, "[记住密码] 读取凭据: userName=$userName, hasPassword=${password != null}, rememberPassword=$rememberPassword")
            
            if (userName != null && password != null) {
                StoredCredentials(userName, password, rememberPassword)
            } else {
                null
            }
        } catch (e: Exception) {
            Log.e(TAG, "[记住密码] 读取凭据失败", e)
            null
        }
    }

    fun clearCredentials() {
        try {
            Log.d(TAG, "[记住密码] 清除凭据")
            encryptedPrefs.edit()
                .remove(KEY_STORED_USER_NAME)
                .remove(KEY_STORED_PASSWORD)
                .remove(KEY_REMEMBER_PASSWORD)
                .commit()
        } catch (e: Exception) {
            Log.e(TAG, "[记住密码] 清除凭据失败", e)
        }
    }

val isRememberPassword: Boolean
        get() = try {
            encryptedPrefs.getBoolean(KEY_REMEMBER_PASSWORD, false)
        } catch (e: Exception) {
            Log.e(TAG, "[记住密码] 读取记住密码状态失败", e)
            false
        }
    
    // ============ 消息 ID 持久化============
    // 用于在退出登录后保留最大消息 ID，避免重新登录时拉取所有离线消息
    
    private val prefs: android.content.SharedPreferences by lazy {
        context.getSharedPreferences("boxim_message_ids", android.content.Context.MODE_PRIVATE)
    }
    
    fun saveMaxPrivateMessageId(userId: Long, maxId: Long) {
        if (userId == 0L || maxId <= 0) return
        val currentMax = getMaxPrivateMessageId(userId)
        if (maxId > currentMax) {
            prefs.edit().putLong("max_private_msg_id_$userId", maxId).apply()
            Log.d(TAG, "[消息ID] 保存私聊最大ID: userId=$userId, maxId=$maxId")
        }
    }
    
    fun getMaxPrivateMessageId(userId: Long): Long {
        if (userId == 0L) return 0L
        return prefs.getLong("max_private_msg_id_$userId", 0L)
    }
    
    fun saveMaxGroupMessageId(userId: Long, maxId: Long) {
        if (userId == 0L || maxId <= 0) return
        val currentMax = getMaxGroupMessageId(userId)
        if (maxId > currentMax) {
            prefs.edit().putLong("max_group_msg_id_$userId", maxId).apply()
            Log.d(TAG, "[消息ID] 保存群聊最大ID: userId=$userId, maxId=$maxId")
        }
    }
    
    fun getMaxGroupMessageId(userId: Long): Long {
        if (userId == 0L) return 0L
        return prefs.getLong("max_group_msg_id_$userId", 0L)
    }
    
    fun clearMaxMessageIds(userId: Long) {
        if (userId == 0L) return
        prefs.edit()
            .remove("max_private_msg_id_$userId")
            .remove("max_group_msg_id_$userId")
            .apply()
        Log.d(TAG, "[消息ID] 清除消息ID记录: userId=$userId")
    }
}

data class StoredCredentials(
    val userName: String,
    val password: String,
    val rememberPassword: Boolean
)
