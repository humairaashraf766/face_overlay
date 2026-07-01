import Flutter
import UIKit

/**
 Main plugin entry-point.

 Channels:
   face_overlay           – FlutterMethodChannel  (initialize / dispose)
   face_overlay/landmarks – FlutterEventChannel   (landmark frames)
 */
public class FaceOverlayPlugin: NSObject, FlutterPlugin {

    // Keep a strong reference to the registrar so CameraManager can look up asset paths
    private static var pluginRegistrar: FlutterPluginRegistrar?

    private var cameraManager: CameraManager?
    private var eventSink: FlutterEventSink?

    // MARK: – Registration

    public static func register(with registrar: FlutterPluginRegistrar) {
        pluginRegistrar = registrar

        let methodCh = FlutterMethodChannel(name: "face_overlay",
                                             binaryMessenger: registrar.messenger())
        let eventCh  = FlutterEventChannel(name: "face_overlay/landmarks",
                                            binaryMessenger: registrar.messenger())

        let instance = FaceOverlayPlugin()
        registrar.addMethodCallDelegate(instance, channel: methodCh)
        eventCh.setStreamHandler(instance)
    }

    // MARK: – Method channel

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "initialize": handleInitialize(call: call, result: result)
        case "dispose":    handleDispose(result: result)
        default:           result(FlutterMethodNotImplemented)
        }
    }

    private func handleInitialize(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard
            let args = call.arguments as? [String: Any],
            let registrar = FaceOverlayPlugin.pluginRegistrar
        else {
            result(FlutterError(code: "INVALID_ARGS", message: "Missing arguments", details: nil))
            return
        }

        // Tear down any previous session
        cameraManager?.stop()
        cameraManager = nil

        let modelPath   = args["modelAssetPath"] as? String ?? "assets/face_landmarker.task"
        let maxFaces    = args["maxFaces"]        as? Int    ?? 1
        let minDetect   = Float(args["minFaceDetectionConfidence"] as? Double ?? 0.5)
        let minPresence = Float(args["minFacePresenceConfidence"]  as? Double ?? 0.5)
        let minTrack    = Float(args["minTrackingConfidence"]      as? Double ?? 0.5)

        // Resolve Flutter asset path → absolute bundle path.
        // Plugin-bundled assets (packages/face_overlay/…) need lookupKey(fromPackage:).
        // App assets (assets/…) use the plain lookup.
        let pluginPrefix = "packages/face_overlay/"
        let assetKey: String
        if modelPath.hasPrefix(pluginPrefix) {
            let relative = String(modelPath.dropFirst(pluginPrefix.count))  // "assets/face_landmarker.task"
            assetKey = registrar.lookupKey(forAsset: relative, fromPackage: "face_overlay")
        } else {
            assetKey = registrar.lookupKey(forAsset: modelPath)
        }
        let resolvedModel = Bundle.main.bundlePath + "/" + assetKey

        let textures = registrar.textures()

        let manager = CameraManager(
            textureRegistry:           textures,
            modelPath:                 resolvedModel,
            maxFaces:                  maxFaces,
            minFaceDetectionConfidence: minDetect,
            minFacePresenceConfidence:  minPresence,
            minTrackingConfidence:      minTrack,
            onLandmarks: { [weak self] data in
                DispatchQueue.main.async { self?.eventSink?(data) }
            }
        )
        cameraManager = manager

        manager.start(
            onReady: { textureId, w, h in
                result(["textureId": textureId, "imageWidth": w, "imageHeight": h])
            },
            onError: { code, msg in
                result(FlutterError(code: code, message: msg, details: nil))
            }
        )
    }

    private func handleDispose(result: @escaping FlutterResult) {
        cameraManager?.stop()
        cameraManager = nil
        result(nil)
    }
}

// MARK: – FlutterStreamHandler

extension FaceOverlayPlugin: FlutterStreamHandler {
    public func onListen(withArguments arguments: Any?,
                         eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        eventSink = events
        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        eventSink = nil
        return nil
    }
}
