import 'dart:math' show atan2;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'landmark_indices.dart';

/// A single normalized 3-D facial landmark.
///
/// [x] and [y] are in the range [0, 1] relative to the source image width/height.
/// [z] is a depth value in image-width units (smaller = closer to camera).
@immutable
class LandmarkPoint {
  /// Normalized x coordinate in [0, 1] relative to image width.
  final double x;

  /// Normalized y coordinate in [0, 1] relative to image height.
  final double y;

  /// Depth value in image-width units; smaller values are closer to the camera.
  final double z;

  /// Creates a [LandmarkPoint] from normalized coordinates.
  const LandmarkPoint(this.x, this.y, this.z);

  /// Creates a [LandmarkPoint] from a raw list `[x, y, z]` as received over the event channel.
  factory LandmarkPoint.fromList(List<Object?> l) => LandmarkPoint(
        (l[0] as num).toDouble(),
        (l[1] as num).toDouble(),
        (l[2] as num).toDouble(),
      );

  /// Converts this normalized point to an absolute [Offset] within [canvasSize].
  /// Pass [mirrorX] = true for front-camera rendering (flips x-axis).
  Offset toOffset(Size canvasSize, {bool mirrorX = false}) {
    final dx = mirrorX ? (1.0 - x) * canvasSize.width : x * canvasSize.width;
    final dy = y * canvasSize.height;
    return Offset(dx, dy);
  }

  @override
  bool operator ==(Object other) =>
      other is LandmarkPoint && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => 'LandmarkPoint(x:${x.toStringAsFixed(4)}, y:${y.toStringAsFixed(4)}, z:${z.toStringAsFixed(4)})';
}

/// Landmarks for a single detected face (478 points from MediaPipe Face Landmarker).
@immutable
class FaceData {
  /// All 478 normalized landmarks in MediaPipe order.
  final List<LandmarkPoint> landmarks;

  /// Creates a [FaceData] with the given landmark list.
  const FaceData({required this.landmarks});

  /// Access a landmark by its MediaPipe index.
  LandmarkPoint operator [](int index) => landmarks[index];

  // ── Convenience getters used by FacePainter ─────────────────────────────

  /// Outer corner of the left eye (viewer's perspective).
  LandmarkPoint get leftEyeOuterCorner  => this[LandmarkIndices.leftEyeOuterCorner];

  /// Inner corner of the left eye.
  LandmarkPoint get leftEyeInnerCorner  => this[LandmarkIndices.leftEyeInnerCorner];

  /// Outer corner of the right eye (viewer's perspective).
  LandmarkPoint get rightEyeOuterCorner => this[LandmarkIndices.rightEyeOuterCorner];

  /// Inner corner of the right eye.
  LandmarkPoint get rightEyeInnerCorner => this[LandmarkIndices.rightEyeInnerCorner];

  /// Landmark on the nose bridge.
  LandmarkPoint get noseBridge          => this[LandmarkIndices.noseBridge];

  /// Tip of the nose.
  LandmarkPoint get noseTip             => this[LandmarkIndices.noseTip];

  /// Topmost forehead landmark.
  LandmarkPoint get foreheadTop         => this[LandmarkIndices.foreheadTop];

  /// Bottommost chin landmark.
  LandmarkPoint get chinBottom          => this[LandmarkIndices.chinBottom];

  /// Leftmost face silhouette landmark (viewer's perspective).
  LandmarkPoint get faceLeft            => this[LandmarkIndices.faceLeft];

  /// Rightmost face silhouette landmark (viewer's perspective).
  LandmarkPoint get faceRight           => this[LandmarkIndices.faceRight];

  /// Roll angle of the face in radians (tilt left/right).
  /// Computed from the line connecting the two eye outer corners.
  double rollAngle(Size canvasSize, {bool mirrorX = false}) {
    final l = leftEyeOuterCorner.toOffset(canvasSize, mirrorX: mirrorX);
    final r = rightEyeOuterCorner.toOffset(canvasSize, mirrorX: mirrorX);
    return atan2(r.dy - l.dy, r.dx - l.dx);
  }
}

/// The result of one face detection frame.
@immutable
class FaceLandmarkResult {
  /// All detected faces in this frame.
  final List<FaceData> faces;

  /// Dimensions of the camera image in which landmarks were detected.
  final Size imageSize;

  /// Creates a [FaceLandmarkResult].
  const FaceLandmarkResult({required this.faces, required this.imageSize});

  /// Whether no faces were detected in this frame.
  bool get isEmpty    => faces.isEmpty;

  /// Whether at least one face was detected in this frame.
  bool get isNotEmpty => faces.isNotEmpty;

  /// Number of faces detected in this frame.
  int  get faceCount  => faces.length;

  /// An empty result with no faces and zero image size.
  static const FaceLandmarkResult empty = FaceLandmarkResult(
    faces: [],
    imageSize: Size.zero,
  );

  @override
  bool operator ==(Object other) =>
      other is FaceLandmarkResult &&
      listEquals(other.faces, faces) &&
      other.imageSize == imageSize;

  @override
  int get hashCode => Object.hash(faces, imageSize);
}
