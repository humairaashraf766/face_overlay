// Face Overlay Plugin — public API.
//
// Exposes a native CameraX / AVFoundation camera that streams Google MediaPipe
// Face Landmarker results to Flutter, where a CustomPainter renders any PNG
// as an AR overlay on detected faces.
//
// Quick start:
//   1. Add your PNG to pubspec.yaml assets.
//   2. final ctrl = FaceOverlayController(
//        overlays: [const OverlayAsset(assetPath: 'assets/overlay.png')],
//      );
//      await ctrl.initialize();
//      // In build(): FaceOverlayView(controller: ctrl)

export 'src/face_landmarks.dart'
    show FaceData, FaceLandmarkResult, LandmarkPoint;
export 'src/face_overlay_controller.dart'
    show FaceOverlayConfig, FaceOverlayController;
export 'src/face_overlay_view.dart' show FaceOverlayView;
export 'src/face_painter.dart' show FacePainter;
export 'src/landmark_indices.dart' show LandmarkIndices;
export 'src/overlay_config.dart' show OverlayAsset;
