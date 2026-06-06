package com.boxim.core.media.picker.internal

import android.content.Context
import android.graphics.Bitmap
import android.graphics.drawable.BitmapDrawable
import android.net.Uri
import androidx.core.content.ContextCompat
import androidx.fragment.app.Fragment
import coil.imageLoader
import coil.request.ImageRequest
import com.luck.picture.lib.engine.CropFileEngine
import com.yalantis.ucrop.UCrop
import com.yalantis.ucrop.UCropImageEngine
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

internal class BoxImCropFileEngine : CropFileEngine {

    private val cropImageEngine = object : UCropImageEngine {
        override fun loadImage(context: Context, url: String, imageView: android.widget.ImageView) {
            if (!com.luck.picture.lib.utils.ActivityCompatHelper.assertValidRequest(context)) return
            ImageRequest.Builder(context)
                .data(url)
                .size(180, 180)
                .target(imageView)
                .build()
                .let { context.imageLoader.enqueue(it) }
        }

        override fun loadImage(
            context: Context,
            url: Uri,
            maxWidth: Int,
            maxHeight: Int,
            call: UCropImageEngine.OnCallbackListener<Bitmap>,
        ) {
            val scope = CoroutineScope(Dispatchers.Main)
            scope.launch {
                val bitmap = withContext(Dispatchers.IO) {
                    val req = ImageRequest.Builder(context)
                        .data(url)
                        .size(
                            if (maxWidth > 0) maxWidth else 1024,
                            if (maxHeight > 0) maxHeight else 1024,
                        )
                        .build()
                    val result = context.imageLoader.execute(req)
                    (result.drawable as? BitmapDrawable)?.bitmap
                }
                call.onCall(bitmap)
            }
        }
    }

    override fun onStartCrop(
        fragment: Fragment?,
        srcUri: Uri?,
        destinationUri: Uri?,
        dataSource: ArrayList<String?>?,
        requestCode: Int,
    ) {
        if (fragment == null || srcUri == null || destinationUri == null) return
        val dataSourceNonNull = ArrayList<String>()
        dataSource?.forEach { if (it != null) dataSourceNonNull.add(it) }
        val uCrop = if (dataSourceNonNull.isEmpty()) {
            UCrop.of<Any?>(srcUri, destinationUri)
        } else {
            UCrop.of(srcUri, destinationUri, dataSourceNonNull)
        }
        val options = buildOptions(fragment.requireContext())
        uCrop.withOptions(options)
        uCrop.setImageEngine(cropImageEngine)
        uCrop.start(fragment.requireContext(), fragment, requestCode)
    }

    private fun buildOptions(context: Context): UCrop.Options {
        val options = UCrop.Options()
        options.setHideBottomControls(false)
        options.setFreeStyleCropEnabled(true)
        options.setShowCropFrame(true)
        options.setShowCropGrid(true)
        options.setCircleDimmedLayer(false)
        options.withAspectRatio(1f, 1f)
        options.setMaxScaleMultiplier(10f)
        options.setToolbarColor(ContextCompat.getColor(context, com.luck.picture.lib.R.color.ps_color_grey))
        options.setStatusBarColor(ContextCompat.getColor(context, com.luck.picture.lib.R.color.ps_color_grey))
        options.setToolbarWidgetColor(
            ContextCompat.getColor(context, com.luck.picture.lib.R.color.ps_color_white),
        )
        return options
    }
}
