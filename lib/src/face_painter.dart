import 'dart:math' show atan2, max, pi;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'face_landmarks.dart';
import 'landmark_indices.dart';
import 'overlay_config.dart';

/// Renders PNG overlays on every detected face.
///
/// The overlay is oriented so its TOP always points toward the forehead
/// and its BOTTOM toward the chin — this works in any device orientation
/// without depending on display rotation.
class FacePainter extends CustomPainter {
  /// The most recent face landmark result to paint.
  final FaceLandmarkResult result;

  /// Overlay assets to render on each detected face.
  final List<OverlayAsset> overlays;

  /// Pre-decoded images keyed by [OverlayAsset.assetPath].
  final Map<String, ui.Image> images;

  /// Whether the source camera is front-facing (mirrors x-axis of landmarks).
  final bool isFrontCamera;

  /// When `true`, draws all 478 landmarks as dots for alignment debugging.
  final bool debugLandmarks;

  /// Creates a [FacePainter].
  const FacePainter({
    required this.result,
    required this.overlays,
    required this.images,
    this.isFrontCamera = false,
    this.debugLandmarks = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final face in result.faces) {
      for (final overlay in overlays) {
        final img = images[overlay.assetPath];
        if (img == null) continue;
        _renderOnFace(canvas, size, face, overlay, img);
      }
      if (debugLandmarks) _paintDebug(canvas, size, face);
    }
  }

  @override
  bool shouldRepaint(FacePainter old) =>
      old.result != result ||
      old.overlays != overlays ||
      old.isFrontCamera != isFrontCamera;

  // ── Overlay rendering ─────────────────────────────────────────────────────

  void _renderOnFace(
    Canvas canvas,
    Size size,
    FaceData face,
    OverlayAsset overlay,
    ui.Image img,
  ) {
    final top   = _pt(face[LandmarkIndices.foreheadTop], size);
    final chin  = _pt(face[LandmarkIndices.chinBottom],  size);
    final left  = _pt(face[LandmarkIndices.faceLeft],    size);
    final right = _pt(face[LandmarkIndices.faceRight],   size);

    final faceH = (chin  - top).distance;
    final faceW = (right - left).distance;

    // Centre between forehead and chin; anchorOffset fine-tunes in face-height units
    final center = Offset(
      (top.dx + chin.dx) / 2 + overlay.anchorOffset.dx * faceH,
      (top.dy + chin.dy) / 2 + overlay.anchorOffset.dy * faceH,
    );

    // Cover the face bounding box; widthScale adds extra margin
    final scaleToFit = max(faceW / img.width, faceH / img.height) * overlay.widthScale;
    final drawW = img.width  * scaleToFit;
    final drawH = img.height * scaleToFit;

    final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
    final dst = Rect.fromCenter(center: center, width: drawW, height: drawH);

    // Rotation: the forehead→chin vector tells us which way is "down" for this
    // face in the current frame.  Subtracting π/2 converts that "down" angle
    // into the canvas rotation so the image top aligns with the forehead.
    // Works in portrait, landscape, and upside-down without any device-rotation
    // bookkeeping.
    final angle = atan2(chin.dy - top.dy, chin.dx - top.dx) - pi / 2;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawImageRect(img, src, dst, Paint()..filterQuality = FilterQuality.high);
    canvas.restore();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Offset _pt(LandmarkPoint lm, Size canvas) =>
      lm.toOffset(canvas, mirrorX: isFrontCamera);

  void _paintDebug(Canvas canvas, Size size, FaceData face) {
    final dot = Paint()
      ..color = const Color(0xCC00FF66)
      ..style = PaintingStyle.fill;
    final anchor = Paint()
      ..color = const Color(0xFFFF3300)
      ..style = PaintingStyle.fill;

    final r = size.shortestSide * 0.003;
    for (int i = 0; i < face.landmarks.length; i++) {
      canvas.drawCircle(_pt(face.landmarks[i], size), r, dot);
    }
    for (final idx in const [
      LandmarkIndices.foreheadTop,
      LandmarkIndices.chinBottom,
      LandmarkIndices.faceLeft,
      LandmarkIndices.faceRight,
    ]) {
      canvas.drawCircle(_pt(face.landmarks[idx], size), r * 3, anchor);
    }
  }
}
