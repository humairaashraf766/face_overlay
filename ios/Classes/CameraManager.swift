import AVFoundation
import Flutter
import UIKit

/**
 Manages an AVFoundation capture session that:
  1. Writes BGRA preview frames to a Flutter texture so the Dart side can
     display them with `Texture(textureId:)`.
  2. Passes every frame to `FaceLandmarkerHelper` for MediaPipe processing.

 Thread model
 ───────────
 - `sessionQueue`  – serial queue for all AVFoundation setup & teardown.
 - `captureOutput` – called on `sessionQueue` by AVFoundation.
 - Flutter texture callbacks happen on the main thread.
 */
class CameraManager: NSObject {

    // MARK: – Dependencies

    private let textureRegistry:  FlutterTextureRegistry
    private let landmarkerHelper: FaceLandmarkerHelper
    private let onLandmarks:      ([String: Any]) -> Void

    // MARK: – AVFoundation

    private var session: AVCaptureSession?
    private let sessionQueue = DispatchQueue(label: "com.example.face_overlay.camera",
                                             qos: .userInteractive)

    // MARK: – Flutter Texture

    private let cameraTexture = PixelBufferTexture()
    private var textureId: Int64 = -1

    // Reported to Dart after camera starts
    private var imageWidth  = 480
    private var imageHeight = 640

    // MARK: – Init

    init(
        textureRegistry:            FlutterTextureRegistry,
        modelPath:                   String,
        maxFaces:                    Int,
        minFaceDetectionConfidence:  Float,
        minFacePresenceConfidence:   Float,
        minTrackingConfidence:       Float,
        onLandmarks:                 @escaping ([String: Any]) -> Void
    ) {
        self.textureRegistry = textureRegistry
        self.onLandmarks     = onLandmarks

        self.landmarkerHelper = FaceLandmarkerHelper(
            modelPath:                  modelPath,
            maxFaces:                   maxFaces,
            minFaceDetectionConfidence: minFaceDetectionConfidence,
            minFacePresenceConfidence:  minFacePresenceConfidence,
            minTrackingConfidence:      minTrackingConfidence
        )
        super.init()
        landmarkerHelper.delegate = self
    }

    // MARK: – Lifecycle

    func start(
        onReady: @escaping (Int64, Int, Int) -> Void,
        onError: @escaping (String, String) -> Void
    ) {
        textureId = textureRegistry.register(cameraTexture)

        sessionQueue.async { [weak self] in
            guard let self else { return }
            do {
                try self.setupSession()
                DispatchQueue.main.async {
                    onReady(self.textureId, self.imageWidth, self.imageHeight)
                }
            } catch {
                DispatchQueue.main.async {
                    onError("CAMERA_ERROR", error.localizedDescription)
                }
            }
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            self?.session?.stopRunning()
            self?.session = nil
        }
        landmarkerHelper.close()
        textureRegistry.unregisterTexture(textureId)
    }

    // MARK: – AVFoundation setup

    private func setupSession() throws {
        let s = AVCaptureSession()
        s.beginConfiguration()
        s.sessionPreset = .vga640x480   // 480 × 640 in portrait

        guard
            let device = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                  for: .video,
                                                  position: .front),
            let input  = try? AVCaptureDeviceInput(device: device),
            s.canAddInput(input)
        else { throw NSError(domain: "FaceOverlay", code: -1,
                             userInfo: [NSLocalizedDescriptionKey: "Front camera unavailable"]) }

        s.addInput(input)

        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: sessionQueue)
        guard s.canAddOutput(output) else {
            throw NSError(domain: "FaceOverlay", code: -2,
                          userInfo: [NSLocalizedDescriptionKey: "Cannot add video output"])
        }
        s.addOutput(output)

        // Mirror + portrait orientation for front camera
        if let conn = output.connection(with: .video) {
            if conn.isVideoMirroringSupported  { conn.isVideoMirrored         = true  }
            if conn.isVideoOrientationSupported { conn.videoOrientation        = .portrait }
        }

        s.commitConfiguration()
        s.startRunning()
        session = s
    }
}

// MARK: – AVCaptureVideoDataOutputSampleBufferDelegate

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {

    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        // 1. Push frame to Flutter texture
        cameraTexture.update(pixelBuffer)
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.textureRegistry.textureFrameAvailable(self.textureId)
        }

        // 2. Run landmark detection (helper throttles internally)
        landmarkerHelper.detect(sampleBuffer: sampleBuffer)
    }
}

// MARK: – FaceLandmarkerHelperDelegate

extension CameraManager: FaceLandmarkerHelperDelegate {
    func landmarkerHelper(_ helper: FaceLandmarkerHelper,
                          didFinishWith result: [String: Any]) {
        onLandmarks(result)
    }
}

// MARK: – PixelBufferTexture

/// Thread-safe Flutter texture that vends camera pixel buffers.
final class PixelBufferTexture: NSObject, FlutterTexture {
    private var buffer: CVPixelBuffer?
    private let lock   = NSLock()

    func update(_ newBuffer: CVPixelBuffer) {
        lock.lock(); defer { lock.unlock() }
        buffer = newBuffer
    }

    func copyPixelBuffer() -> Unmanaged<CVPixelBuffer>? {
        lock.lock(); defer { lock.unlock() }
        guard let b = buffer else { return nil }
        return .passRetained(b)
    }
}
