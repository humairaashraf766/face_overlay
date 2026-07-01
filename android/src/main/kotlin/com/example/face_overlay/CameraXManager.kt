package com.example.face_overlay

import android.annotation.SuppressLint
import android.app.Activity
import android.content.Context
import android.hardware.display.DisplayManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Size
import android.view.Surface
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import androidx.lifecycle.ProcessLifecycleOwner
import io.flutter.plugin.common.EventChannel
import io.flutter.view.TextureRegistry
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class CameraXManager(
    private val context:      Context,
    private val activity:     Activity,
    private val textureEntry: TextureRegistry.SurfaceTextureEntry,
    modelAssetPath:            String,
    maxFaces:                  Int,
    minFaceDetectionConfidence: Float,
    minFacePresenceConfidence:  Float,
    minTrackingConfidence:      Float,
) : EventChannel.StreamHandler {

    private val executor: ExecutorService = Executors.newSingleThreadExecutor()
    private var cameraProvider: ProcessCameraProvider? = null
    @Volatile private var eventSink: EventChannel.EventSink? = null

    // EventSink must be called on the main (platform) thread
    private val mainHandler = Handler(Looper.getMainLooper())

    private val targetWidth  = 480
    private val targetHeight = 640

    // Kept so DisplayListener can update setTargetRotation on orientation changes
    private var analysisUseCase: ImageAnalysis? = null
    private var previewUseCase:  Preview? = null

    private val landmarkerHelper = FaceLandmarkerHelper(
        context                    = context,
        modelAssetPath             = modelAssetPath,
        maxFaces                   = maxFaces,
        minFaceDetectionConfidence = minFaceDetectionConfidence,
        minFacePresenceConfidence  = minFacePresenceConfidence,
        minTrackingConfidence      = minTrackingConfidence,
        onResult = { data -> mainHandler.post { eventSink?.success(data) } },
        onError  = { msg  -> mainHandler.post { eventSink?.error("LANDMARK_ERROR", msg, null) } },
    )

    // Keeps ImageAnalysis.targetRotation in sync with the physical display so
    // rotationDegrees is always correct for the current canvas orientation.
    private val displayManager by lazy {
        context.getSystemService(Context.DISPLAY_SERVICE) as DisplayManager
    }

    private val displayListener = object : DisplayManager.DisplayListener {
        override fun onDisplayChanged(displayId: Int) {
            val rotation = currentDisplayRotation()
            previewUseCase?.setTargetRotation(rotation)
            analysisUseCase?.setTargetRotation(rotation)
        }
        override fun onDisplayAdded(displayId: Int) {}
        override fun onDisplayRemoved(displayId: Int) {}
    }

    @Suppress("DEPRECATION")
    private fun currentDisplayRotation(): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R)
            activity.display?.rotation ?: Surface.ROTATION_0
        else
            activity.windowManager.defaultDisplay.rotation

    // ── Start / Stop ─────────────────────────────────────────────────────────

    @SuppressLint("UnsafeOptInUsageError")
    fun start(
        onReady: (width: Int, height: Int) -> Unit,
        onError: (code: String, message: String) -> Unit,
    ) {
        displayManager.registerDisplayListener(displayListener, mainHandler)

        val future = ProcessCameraProvider.getInstance(context)
        future.addListener({
            runCatching {
                val provider = future.get()
                cameraProvider = provider

                // ── Preview → Flutter Texture ────────────────────────────
                val preview = Preview.Builder()
                    .setTargetResolution(Size(targetWidth, targetHeight))
                    .setTargetRotation(currentDisplayRotation())
                    .build()

                previewUseCase = preview

                preview.setSurfaceProvider { req ->
                    val st = textureEntry.surfaceTexture()
                    st.setDefaultBufferSize(req.resolution.width, req.resolution.height)
                    val surface = Surface(st)
                    req.provideSurface(surface, ContextCompat.getMainExecutor(context)) {
                        surface.release()
                    }
                }

                // ── ImageAnalysis → MediaPipe ────────────────────────────
                val analysis = ImageAnalysis.Builder()
                    .setTargetResolution(Size(targetWidth, targetHeight))
                    .setTargetRotation(currentDisplayRotation())
                    .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                    .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_RGBA_8888)
                    .build()

                analysisUseCase = analysis

                analysis.setAnalyzer(executor) { proxy ->
                    landmarkerHelper.detectLiveStream(proxy)
                }

                val selector = CameraSelector.Builder()
                    .requireLensFacing(CameraSelector.LENS_FACING_FRONT)
                    .build()

                provider.unbindAll()
                provider.bindToLifecycle(
                    ProcessLifecycleOwner.get(),
                    selector,
                    preview,
                    analysis,
                )

                onReady(targetWidth, targetHeight)
            }.onFailure { e ->
                onError("CAMERA_ERROR", e.message ?: "Unknown camera error")
            }
        }, ContextCompat.getMainExecutor(context))
    }

    fun stop() {
        displayManager.unregisterDisplayListener(displayListener)
        eventSink = null
        landmarkerHelper.close()
        if (!executor.isShutdown) executor.shutdown()
        cameraProvider?.unbindAll()
        cameraProvider = null
        analysisUseCase = null
        previewUseCase  = null
        try { textureEntry.release() } catch (_: Exception) {}
    }

    // ── EventChannel.StreamHandler ───────────────────────────────────────────

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }
}
