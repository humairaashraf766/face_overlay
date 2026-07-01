package com.example.face_overlay

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Matrix
import android.os.SystemClock
import androidx.camera.core.ImageProxy
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarker
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarkerResult
import com.google.mediapipe.framework.image.MPImage

/**
 * Wraps the MediaPipe [FaceLandmarker] configured for LIVE_STREAM mode.
 *
 * Frames are submitted via [detectLiveStream]; results are delivered
 * asynchronously on the calling thread through [onResult].
 *
 * Model asset path must be relative to the Android AssetManager root.
 * Flutter places app assets under `flutter_assets/`, so pass
 * `"flutter_assets/assets/face_landmarker.task"` for a pubspec asset declared
 * as `assets/face_landmarker.task`.
 */
class FaceLandmarkerHelper(
    private val context:  Context,
    modelAssetPath:        String,
    maxFaces:              Int,
    minFaceDetectionConfidence: Float,
    minFacePresenceConfidence:  Float,
    minTrackingConfidence:      Float,
    private val onResult: (Map<String, Any>) -> Unit,
    private val onError:  (String) -> Unit,
) {
    private var landmarker: FaceLandmarker? = null

    // Flutter's AssetManager path prefix
    private val resolvedPath = if (modelAssetPath.startsWith("flutter_assets/"))
        modelAssetPath
    else
        "flutter_assets/$modelAssetPath"

    init {
        setup(maxFaces, minFaceDetectionConfidence, minFacePresenceConfidence, minTrackingConfidence)
    }

    private fun setup(
        maxFaces: Int,
        minDetection: Float,
        minPresence:  Float,
        minTracking:  Float,
    ) {
        try {
            val baseOpts = BaseOptions.builder()
                .setModelAssetPath(resolvedPath)
                .build()

            val opts = FaceLandmarker.FaceLandmarkerOptions.builder()
                .setBaseOptions(baseOpts)
                .setRunningMode(RunningMode.LIVE_STREAM)
                .setNumFaces(maxFaces)
                .setMinFaceDetectionConfidence(minDetection)
                .setMinFacePresenceConfidence(minPresence)
                .setMinTrackingConfidence(minTracking)
                .setOutputFaceBlendshapes(false)
                .setResultListener(::handleResult)
                .setErrorListener { err -> onError(err.message ?: "MediaPipe error") }
                .build()

            landmarker = FaceLandmarker.createFromOptions(context, opts)
        } catch (e: Exception) {
            onError("FaceLandmarker setup failed: ${e.message}")
        }
    }

    /**
     * Submit an [ImageProxy] (RGBA_8888) for asynchronous landmark detection.
     * Closes the proxy when done.
     *
     * CameraX ImageAnalysis frames arrive in the sensor's native orientation
     * (usually landscape). We rotate by [ImageProxy.imageInfo.rotationDegrees]
     * so MediaPipe receives an upright portrait image and returns landmarks
     * whose x/y match the Flutter canvas coordinate space.
     */
    fun detectLiveStream(imageProxy: ImageProxy) {
        val lm = landmarker ?: run { imageProxy.close(); return }
        try {
            val rotation = imageProxy.imageInfo.rotationDegrees
            val raw = imageProxy.toBitmap()
            val bitmap = if (rotation != 0) {
                val matrix = Matrix().apply { postRotate(rotation.toFloat()) }
                val rotated = Bitmap.createBitmap(raw, 0, 0, raw.width, raw.height, matrix, true)
                raw.recycle()
                rotated
            } else {
                raw
            }
            val mpImage = BitmapImageBuilder(bitmap).build()
            lm.detectAsync(mpImage, SystemClock.uptimeMillis())
        } catch (e: Exception) {
            onError("Detection error: ${e.message}")
        } finally {
            imageProxy.close()
        }
    }

    private fun handleResult(result: FaceLandmarkerResult, input: MPImage) {
        val facesData: List<Map<String, Any>> = result.faceLandmarks().map { landmarks ->
            // Each landmark is a List<List<Float>> — [x, y, z]
            val pts: List<List<Float>> = landmarks.map { lm -> listOf(lm.x(), lm.y(), lm.z()) }
            mapOf("landmarks" to pts)
        }
        onResult(
            mapOf(
                "faces"       to facesData,
                "imageWidth"  to input.width,
                "imageHeight" to input.height,
            )
        )
    }

    fun close() {
        landmarker?.close()
        landmarker = null
    }
}
