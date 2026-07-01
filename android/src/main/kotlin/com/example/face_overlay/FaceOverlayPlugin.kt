package com.example.face_overlay

import android.app.Activity
import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.view.TextureRegistry

/**
 * Main Flutter plugin entry-point.
 *
 * Channels:
 *   face_overlay          — MethodChannel (initialize / dispose)
 *   face_overlay/landmarks — EventChannel  (FaceLandmarkerResult frames)
 */
class FaceOverlayPlugin : FlutterPlugin, MethodCallHandler, ActivityAware {

    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel
    private lateinit var textureRegistry: TextureRegistry
    private lateinit var appContext: Context

    private var activityBinding: ActivityPluginBinding? = null
    private var cameraManager: CameraXManager? = null

    companion object {
        private const val METHOD_CH = "face_overlay"
        private const val EVENT_CH  = "face_overlay/landmarks"
    }

    // ── FlutterPlugin ────────────────────────────────────────────────────────

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext     = binding.applicationContext
        textureRegistry = binding.textureRegistry

        methodChannel = MethodChannel(binding.binaryMessenger, METHOD_CH)
        methodChannel.setMethodCallHandler(this)

        eventChannel = EventChannel(binding.binaryMessenger, EVENT_CH)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel.setMethodCallHandler(null)
        tearDown()
    }

    // ── MethodCallHandler ────────────────────────────────────────────────────

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "initialize" -> handleInitialize(call, result)
            "dispose"    -> handleDispose(result)
            else         -> result.notImplemented()
        }
    }

    private fun handleInitialize(call: MethodCall, result: Result) {
        val activity = activityBinding?.activity
            ?: return result.error("NO_ACTIVITY", "Activity unavailable", null)

        // Tear down any previous session before starting a new one
        tearDown()

        val modelPath  = call.argument<String>("modelAssetPath") ?: "assets/face_landmarker.task"
        val maxFaces   = call.argument<Int>("maxFaces")          ?: 1
        val minDetect  = (call.argument<Double>("minFaceDetectionConfidence") ?: 0.5).toFloat()
        val minPresent = (call.argument<Double>("minFacePresenceConfidence")  ?: 0.5).toFloat()
        val minTrack   = (call.argument<Double>("minTrackingConfidence")      ?: 0.5).toFloat()

        val textureEntry = textureRegistry.createSurfaceTexture()

        val manager = CameraXManager(
            context      = appContext,
            activity     = activity,
            textureEntry = textureEntry,
            modelAssetPath              = modelPath,
            maxFaces                    = maxFaces,
            minFaceDetectionConfidence  = minDetect,
            minFacePresenceConfidence   = minPresent,
            minTrackingConfidence       = minTrack,
        )

        eventChannel.setStreamHandler(manager)
        cameraManager = manager

        manager.start(
            onReady = { w, h ->
                result.success(
                    mapOf("textureId" to textureEntry.id(), "imageWidth" to w, "imageHeight" to h)
                )
            },
            onError = { code, msg -> result.error(code, msg, null) },
        )
    }

    private fun handleDispose(result: Result) {
        tearDown()
        result.success(null)
    }

    private fun tearDown() {
        cameraManager?.stop()
        cameraManager = null
    }

    // ── ActivityAware ────────────────────────────────────────────────────────

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
    }

    override fun onDetachedFromActivityForConfigChanges() { activityBinding = null }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activityBinding = binding
    }

    override fun onDetachedFromActivity() { activityBinding = null }
}
