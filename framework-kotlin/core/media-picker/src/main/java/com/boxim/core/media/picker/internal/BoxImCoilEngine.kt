package com.boxim.core.media.picker.internal

import android.content.Context
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.widget.ImageView
import coil.imageLoader
import coil.request.ImageRequest
import coil.transform.RoundedCornersTransformation
import com.luck.picture.lib.config.PictureMimeType
import com.luck.picture.lib.engine.ImageEngine
import com.luck.picture.lib.utils.ActivityCompatHelper
import java.util.concurrent.Executors

internal class BoxImCoilEngine : ImageEngine {

    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun loadImage(context: Context?, url: String?, imageView: ImageView?) {
        if (context == null || imageView == null || !ActivityCompatHelper.assertValidRequest(context)) return
        ImageRequest.Builder(context).data(url).target(imageView).build().let {
            context.imageLoader.enqueue(it)
        }
    }

    override fun loadImage(
        context: Context?,
        imageView: ImageView?,
        url: String?,
        maxWidth: Int,
        maxHeight: Int,
    ) {
        if (context == null || !ActivityCompatHelper.assertValidRequest(context)) return
        val builder = ImageRequest.Builder(context).data(url)
        if (maxWidth > 0 && maxHeight > 0) builder.size(maxWidth, maxHeight)
        imageView?.let { builder.target(it) }
        context.imageLoader.enqueue(builder.build())
    }

    override fun loadAlbumCover(context: Context?, url: String?, imageView: ImageView?) {
        if (context == null || imageView == null || !ActivityCompatHelper.assertValidRequest(context)) return
        imageView.scaleType = ImageView.ScaleType.CENTER_CROP
        ImageRequest.Builder(context)
            .data(url)
            .transformations(RoundedCornersTransformation(8f))
            .size(180, 180)
            .placeholder(com.luck.picture.lib.R.drawable.ps_image_placeholder)
            .target(imageView)
            .build()
            .let { context.imageLoader.enqueue(it) }
    }

    override fun loadGridImage(context: Context?, url: String?, imageView: ImageView?) {
        if (context == null || imageView == null || !ActivityCompatHelper.assertValidRequest(context)) return
        imageView.scaleType = ImageView.ScaleType.CENTER_CROP
        if (url.isNullOrEmpty()) {
            imageView.setImageResource(com.luck.picture.lib.R.drawable.ps_image_placeholder)
            return
        }
        val isVideo = PictureMimeType.isUrlHasVideo(url) ||
            (url.startsWith("content: // ") &&


                context.contentResolver.getType(Uri.parse(url))?.startsWith("video/") == true)
        if (isVideo) {
            executor.execute {
                val bitmap = getVideoThumbnail(context, url)
                mainHandler.post {
                    if (ActivityCompatHelper.assertValidRequest(context)) {
                        if (bitmap != null) {
                            imageView.setImageBitmap(bitmap)
                        } else {
                            imageView.setImageResource(com.luck.picture.lib.R.drawable.ps_image_placeholder)
                        }
                    }
                }
            }
            imageView.setImageResource(com.luck.picture.lib.R.drawable.ps_image_placeholder)
            return
        }
        ImageRequest.Builder(context)
            .data(url)
            .size(270, 270)
            .placeholder(com.luck.picture.lib.R.drawable.ps_image_placeholder)
            .target(imageView)
            .build()
            .let { context.imageLoader.enqueue(it) }
    }

    private fun getVideoThumbnail(context: Context, path: String): Bitmap? {
        return try {
            val retriever = MediaMetadataRetriever()
            if (PictureMimeType.isContent(path)) {
                retriever.setDataSource(context, Uri.parse(path))
            } else {
                retriever.setDataSource(path)
            }
            val frame = retriever.getFrameAtTime(0, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
            retriever.release()
            frame
        } catch (_: Exception) {
            null
        }
    }

    override fun pauseRequests(context: Context?) {}
    override fun resumeRequests(context: Context?) {}
}
