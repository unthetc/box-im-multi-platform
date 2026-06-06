package com.boxim.core.media.picker.internal

import android.content.Context
import android.net.Uri
import android.view.View
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.PlayerView
import com.luck.picture.lib.config.PictureMimeType
import com.luck.picture.lib.config.SelectorConfig
import com.luck.picture.lib.config.SelectorProviders
import com.luck.picture.lib.engine.VideoPlayerEngine
import com.luck.picture.lib.entity.LocalMedia
import com.luck.picture.lib.interfaces.OnPlayerListener
import java.io.File
import java.util.concurrent.CopyOnWriteArrayList

internal class BoxImVideoPlayerEngine : VideoPlayerEngine<PlayerView> {

    private val listeners = CopyOnWriteArrayList<OnPlayerListener>()

    override fun onCreateVideoPlayer(context: Context?): View? {
        if (context == null) return null
        return PlayerView(context).apply { useController = false }
    }

    override fun onStarPlayer(player: PlayerView?, media: LocalMedia?) {
        val p = player?.player ?: return
        val path = media?.availablePath ?: return
        val mediaItem = when {
            PictureMimeType.isContent(path) -> MediaItem.fromUri(Uri.parse(path))
            PictureMimeType.isHasHttp(path) -> MediaItem.fromUri(path)
            else -> MediaItem.fromUri(Uri.fromFile(File(path)))
        }
        val config: SelectorConfig? = SelectorProviders.instance?.selectorConfig
        p.repeatMode = if (config?.isLoopAutoPlay == true) Player.REPEAT_MODE_ALL else Player.REPEAT_MODE_OFF
        p.setMediaItem(mediaItem)
        p.prepare()
        p.play()
    }

    override fun onResume(player: PlayerView?) {
        player?.player?.play()
    }

    override fun onPause(player: PlayerView?) {
        player?.player?.pause()
    }

    override fun isPlaying(player: PlayerView?): Boolean = player?.player?.isPlaying ?: false

    override fun addPlayListener(playerListener: OnPlayerListener?) {
        if (playerListener != null && !listeners.contains(playerListener)) {
            listeners.add(playerListener)
        }
    }

    override fun removePlayListener(playerListener: OnPlayerListener?) {
        if (playerListener != null) {
            listeners.remove(playerListener)
        } else {
            listeners.clear()
        }
    }

    override fun onPlayerAttachedToWindow(player: PlayerView?) {
        val context = player?.context ?: return
        val exoPlayer = ExoPlayer.Builder(context).build()
        player.player = exoPlayer
        exoPlayer.addListener(object : Player.Listener {
            override fun onPlaybackStateChanged(playbackState: Int) {
                when (playbackState) {
                    Player.STATE_READY -> listeners.forEach { it.onPlayerReady() }
                    Player.STATE_BUFFERING -> listeners.forEach { it.onPlayerLoading() }
                    Player.STATE_ENDED -> listeners.forEach { it.onPlayerEnd() }
                }
            }

            override fun onPlayerError(error: androidx.media3.common.PlaybackException) {
                listeners.forEach { it.onPlayerError() }
            }
        })
    }

    override fun onPlayerDetachedFromWindow(player: PlayerView?) {
        val p = player?.player
        if (p != null) {
            p.release()
            player.player = null
        }
    }

    override fun destroy(player: PlayerView?) {
        player?.player?.release()
    }
}
