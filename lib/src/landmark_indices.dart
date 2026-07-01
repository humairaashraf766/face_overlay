/// MediaPipe Face Landmarker produces 478 landmarks (0-467 face mesh + 468-477 iris).
///
/// This class provides named constants for the indices most commonly used when
/// positioning AR overlays. Full mesh topology:
/// https://github.com/google/mediapipe/blob/master/mediapipe/modules/face_geometry/data/canonical_face_model_uv_visualization.png
abstract final class LandmarkIndices {
  // ── Eyes (left = viewer's left in image; right = viewer's right) ─────────

  /// Outer corner of the left eye (viewer perspective).
  static const int leftEyeOuterCorner  = 33;

  /// Inner corner of the left eye.
  static const int leftEyeInnerCorner  = 133;

  /// Top of the left eye aperture.
  static const int leftEyeTop          = 159;

  /// Bottom of the left eye aperture.
  static const int leftEyeBottom       = 145;

  /// Iris centre of the left eye (landmark 468, requires Face Landmarker v2).
  static const int leftIrisCenter      = 468;

  /// Outer corner of the right eye (viewer perspective).
  static const int rightEyeOuterCorner = 263;

  /// Inner corner of the right eye.
  static const int rightEyeInnerCorner = 362;

  /// Top of the right eye aperture.
  static const int rightEyeTop         = 386;

  /// Bottom of the right eye aperture.
  static const int rightEyeBottom      = 374;

  /// Iris centre of the right eye (landmark 473, requires Face Landmarker v2).
  static const int rightIrisCenter     = 473;

  // ── Nose ─────────────────────────────────────────────────────────────────

  /// Tip of the nose.
  static const int noseTip    = 1;

  /// Bridge of the nose (between the eyes).
  static const int noseBridge = 6;

  // ── Mouth ─────────────────────────────────────────────────────────────────

  /// Centre of the upper lip.
  static const int upperLipCenter = 13;

  /// Centre of the lower lip.
  static const int lowerLipCenter = 14;

  /// Left corner of the mouth (viewer's perspective).
  static const int mouthLeft      = 61;

  /// Right corner of the mouth (viewer's perspective).
  static const int mouthRight     = 291;

  // ── Eyebrows ──────────────────────────────────────────────────────────────

  /// Inner end of the left eyebrow (closest to the nose).
  static const int leftEyebrowInner  = 55;

  /// Outer end of the left eyebrow.
  static const int leftEyebrowOuter  = 46;

  /// Inner end of the right eyebrow (closest to the nose).
  static const int rightEyebrowInner = 285;

  /// Outer end of the right eyebrow.
  static const int rightEyebrowOuter = 276;

  // ── Face silhouette ───────────────────────────────────────────────────────

  /// Topmost forehead point on the face silhouette.
  static const int foreheadTop = 10;

  /// Bottommost chin point on the face silhouette.
  static const int chinBottom  = 152;

  /// Leftmost point on the face silhouette (viewer's perspective).
  static const int faceLeft    = 234;

  /// Rightmost point on the face silhouette (viewer's perspective).
  static const int faceRight   = 454;

  // ── Overlay anchors (aliases for clarity) ────────────────────────────────

  /// Used as the glasses left anchor (outer corner, viewer's left).
  static const int glassesLeftOuter  = leftEyeOuterCorner;   // 33

  /// Used as the glasses right anchor (outer corner, viewer's right).
  static const int glassesRightOuter = rightEyeOuterCorner;  // 263

  /// Inner left anchor for glasses (viewer's left).
  static const int glassesLeftInner  = leftEyeInnerCorner;   // 133

  /// Inner right anchor for glasses (viewer's right).
  static const int glassesRightInner = rightEyeInnerCorner;  // 362

  /// Nose bridge anchor for glasses.
  static const int glassesNoseBridge = noseBridge;            // 6
}
