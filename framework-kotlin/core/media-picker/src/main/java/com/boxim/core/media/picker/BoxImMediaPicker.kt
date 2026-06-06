package com.boxim.core.media.picker

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import android.net.Uri
import android.widget.Toast
import androidx.fragment.app.Fragment
import com.boxim.core.media.picker.internal.BoxImCoilEngine
import com.boxim.core.media.picker.internal.BoxImCompressFileEngine
import com.boxim.core.media.picker.internal.BoxImCropFileEngine
import com.boxim.core.media.picker.internal.BoxImVideoPlayerEngine
import com.luck.picture.lib.basic.PictureSelector
import com.luck.picture.lib.config.PictureMimeType
import com.luck.picture.lib.config.SelectMimeType
import com.luck.picture.lib.entity.LocalMedia
import com.luck.picture.lib.interfaces.OnMediaEditInterceptListener
import com.luck.picture.lib.interfaces.OnPermissionDeniedListener
import com.luck.picture.lib.interfaces.OnResultCallbackListener
import com.luck.picture.lib.utils.DateUtils
import java.io.File

object BoxImMediaPicker {

    private val imageEngine = BoxImCoilEngine()
    private val compressEngine = BoxImCompressFileEngine()
    private val cropEngine = BoxImCropFileEngine()
    private val videoEngine = BoxImVideoPlayerEngine()

    private val permissionDeniedListener = object : OnPermissionDeniedListener {
        override fun onDenied(
            fragment: Fragment,
            permissions: Array<String>,
            requestType: Int,
            callback: com.luck.picture.lib.interfaces.OnCallbackListener<Boolean>?,
        ) {
            Toast.makeText(
                fragment.requireContext(),
                fragment.getString(R.string.media_picker_permission_denied),
                Toast.LENGTH_SHORT,
            ).show()
            callback?.onCall(false)
        }
    }

    private val editMediaListener = object : OnMediaEditInterceptListener {
        override fun onStartMediaEdit(
            fragment: Fragment?,
            currentLocalMedia: LocalMedia?,
            requestCode: Int,
        ) {
            if (fragment == null || currentLocalMedia == null) return
            val path = currentLocalMedia.availablePath ?: return
            val srcUri = if (PictureMimeType.isContent(path) || PictureMimeType.isHasHttp(path)) {
                Uri.parse(path)
            } else {
                Uri.fromFile(File(path))
            }
            val ctx = fragment.requireContext()
            val fileName = DateUtils.getCreateFileName("CROP_") + ".jpg"
            val outputFile = File(ctx.cacheDir, fileName)
            val destinationUri = Uri.fromFile(outputFile)
            val dataSource = arrayListOf<String?>(path)
            cropEngine.onStartCrop(fragment, srcUri, destinationUri, dataSource, requestCode)
        }
    }

    fun openGallery(
        activity: Activity,
        request: MediaPickRequest,
        onCancel: () -> Unit = {},
        onResult: (List<Uri>) -> Unit,
    ) {
        val mimeType = when (request.mime) {
            MediaPickMime.IMAGE -> SelectMimeType.ofImage()
            MediaPickMime.VIDEO -> SelectMimeType.ofVideo()
            MediaPickMime.IMAGE_OR_VIDEO -> SelectMimeType.ofAll()
        }
        val builder = PictureSelector.create(activity)
            .openGallery(mimeType)
            .setImageEngine(imageEngine)
            .setVideoPlayerEngine(videoEngine)
            .setPermissionDeniedListener(permissionDeniedListener)
            .setMaxSelectNum(request.maxSelectNum.coerceAtLeast(1))

        if (request.mime == MediaPickMime.IMAGE_OR_VIDEO) {
            builder.isWithSelectVideoImage(false)
            builder.setMaxVideoSelectNum(1)
        }

        if (request.enableCompress) {
            builder.setCompressEngine(compressEngine)
        }
        if (request.enablePreviewCrop) {
            builder.setEditMediaInterceptListener(editMediaListener)
        }

        builder.forResult(object : OnResultCallbackListener<LocalMedia?> {
            override fun onResult(result: ArrayList<LocalMedia?>) {
                val uris = result.filterNotNull().mapNotNull { it.toPickUri() }
                if (uris.isNotEmpty()) onResult(uris)
            }

            override fun onCancel() {
                onCancel()
            }
        })
    }

    fun pickImages(
        activity: Activity,
        maxSelectNum: Int,
        enableCompress: Boolean = true,
        enablePreviewCrop: Boolean = true,
        onCancel: () -> Unit = {},
        onResult: (List<Uri>) -> Unit,
    ) {
        openGallery(
            activity = activity,
            request = MediaPickRequest(
                mime = MediaPickMime.IMAGE,
                maxSelectNum = maxSelectNum,
                enableCompress = enableCompress,
                enablePreviewCrop = enablePreviewCrop,
            ),
            onCancel = onCancel,
            onResult = onResult,
        )
    }

    fun pickVideos(
        activity: Activity,
        maxSelectNum: Int = 1,
        onCancel: () -> Unit = {},
        onResult: (List<Uri>) -> Unit,
    ) {
        openGallery(
            activity = activity,
            request = MediaPickRequest(
                mime = MediaPickMime.VIDEO,
                maxSelectNum = maxSelectNum,
            ),
            onCancel = onCancel,
            onResult = onResult,
        )
    }

        val builder = PictureSelector.create(activity)
            .openGallery(SelectMimeType.ofAll())
            .setImageEngine(imageEngine)
            .setVideoPlayerEngine(videoEngine)
            .setPermissionDeniedListener(permissionDeniedListener)
            .setMaxSelectNum(maxImages.coerceAtLeast(1))
            .isWithSelectVideoImage(false)
            .setMaxVideoSelectNum(1)
            .setCompressEngine(compressEngine)
        if (enablePreviewCrop) {
            builder.setEditMediaInterceptListener(editMediaListener)
        }
        builder.forResult(object : OnResultCallbackListener<LocalMedia?> {
                override fun onResult(result: ArrayList<LocalMedia?>) {
                    val medias = result.filterNotNull()
                    if (medias.isEmpty()) return
                    val video = medias.firstOrNull { PictureMimeType.isHasVideo(it.mimeType) }?.toPickUri()
                    if (video != null) {
                        onResult(emptyList(), video)
                        return
                    }
                    onResult(medias.mapNotNull { it.toPickUri() }, null)
                }

                override fun onCancel() {
                    onCancel()
                }
            })
    }

    fun pickSingleImage(
        activity: Activity,
        enableCompress: Boolean = false,
        enablePreviewCrop: Boolean = false,
        onCancel: () -> Unit = {},
        onResult: (Uri) -> Unit,
    ) {
        openGallery(
            activity = activity,
            request = MediaPickRequest(
                mime = MediaPickMime.IMAGE,
                maxSelectNum = 1,
                enableCompress = enableCompress,
                enablePreviewCrop = enablePreviewCrop,
            ),
            onCancel = onCancel,
            onResult = { uris -> uris.firstOrNull()?.let(onResult) },
        )
    }
}

fun Context.findHostActivity(): Activity? {
    var ctx: Context? = this
    while (ctx != null) {
        if (ctx is Activity) return ctx
        ctx = (ctx as? ContextWrapper)?.baseContext
    }
    return null
}
