import Foundation
import MediaPipeTasksVision

// MARK: – Delegate protocol

protocol FaceLandmarkerHelperDelegate: AnyObject {
    func landmarkerHelper(_ helper: FaceLandmarkerHelper,
                          didFinishWith result: [String: Any])
}

/**
 Wraps the MediaPipe `FaceLandmarker` in LIVE_STREAM mode.

 Frames arrive via `detect(sampleBuffer:)` and landmark results are
 delivered asynchronously on an arbitrary thread via `delegate`.
 To reduce CPU usage, every other frame is skipped (configurable via
 `detectionInterval`).
 */
final class FaceLandmarkerHelper: NSObject {

    weak var delegate: FaceLandmarkerHelperDelegate?

    /// Process 1 in every N frames. Default 2 (≈ 15 fps at 30 fps input).
    var detectionInterval: Int = 2

    private var landmarker: FaceLandmarker?
    private var frameCount = 0

    // MARK: – Init

    init(
        modelPath:                  String,
        maxFaces:                   Int,
        minFaceDetectionConfidence: Float,
        minFacePresenceConfidence:  Float,
        minTrackingConfidence:      Float
    ) {
        super.init()
        setup(
            modelPath:                  modelPath,
            maxFaces:                   maxFaces,
            minFaceDetectionConfidence: minFaceDetectionConfidence,
            minFacePresenceConfidence:  minFacePresenceConfidence,
            minTrackingConfidence:      minTrackingConfidence
        )
    }

    private func setup(
        modelPath:                  String,
        maxFaces:                   Int,
        minFaceDetectionConfidence: Float,
        minFacePresenceConfidence:  Float,
        minTrackingConfidence:      Float
    ) {
        do {
            let options = FaceLandmarkerOptions()
            options.baseOptions.modelAssetPath        = modelPath
            options.runningMode                       = .liveStream
            options.numFaces                          = maxFaces
            options.minFaceDetectionConfidence        = minFaceDetectionConfidence
            options.minFacePresenceConfidence         = minFacePresenceConfidence
            options.minTrackingConfidence             = minTrackingConfidence
            options.faceLandmarkerLiveStreamDelegate  = self

            landmarker = try FaceLandmarker(options: options)
        } catch {
            print("FaceOverlay: FaceLandmarker init failed — \(error)")
        }
    }

    // MARK: – Detection

    func detect(sampleBuffer: CMSampleBuffer) {
        frameCount += 1
        guard frameCount % detectionInterval == 0 else { return }

        guard let lm = landmarker else { return }

        do {
            let ts    = Int(Date().timeIntervalSince1970 * 1_000)
            let image = try MPImage(sampleBuffer: sampleBuffer)
            try lm.detectAsync(image: image, timestampInMilliseconds: ts)
        } catch {
            print("FaceOverlay: detection error — \(error)")
        }
    }

    func close() {
        landmarker = nil
    }
}

// MARK: – FaceLandmarkerLiveStreamDelegate

extension FaceLandmarkerHelper: FaceLandmarkerLiveStreamDelegate {

    func faceLandmarker(
        _ faceLandmarker: FaceLandmarker,
        didFinishDetection result: FaceLandmarkerResult?,
        timestampInMilliseconds: Int,
        error: Error?
    ) {
        guard let result else { return }

        // result.faceLandmarks: [[NormalizedLandmark]]
        let facesData: [[String: Any]] = result.faceLandmarks.map { landmarks in
            let pts: [[Float]] = landmarks.map { lm in [lm.x, lm.y, lm.z] }
            return ["landmarks": pts]
        }

        let payload: [String: Any] = [
            "faces":       facesData,
            "imageWidth":  480,
            "imageHeight": 640,
        ]

        delegate?.landmarkerHelper(self, didFinishWith: payload)
    }
}
