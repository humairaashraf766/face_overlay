import 'package:flutter/painting.dart';

/// Describes a PNG image to render on every detected face.
///
/// The image is centred between the forehead and chin landmarks and scaled
/// to cover the face bounding box.  Its top always points toward the forehead
/// and bottom toward the chin, so it tracks naturally in any device orientation.
///
/// Example:
/// ```dart
/// const OverlayAsset(assetPath: 'assets/overlay.png')
/// ```
class OverlayAsset {
  /// Flutter asset path declared in `pubspec.yaml` under `flutter: assets:`.
  final String assetPath;

  /// Extra size multiplier applied on top of the face-cover scale.
  /// 1.0 = exactly fills the face bounding box; 1.2 = 20 % larger.
  final double widthScale;

  /// Fine-tunes the centre in fractions of face height.
  /// Positive x → right, positive y → down.
  final Offset anchorOffset;

  /// Creates an [OverlayAsset].
  const OverlayAsset({
    required this.assetPath,
    this.widthScale = 1.5,
    this.anchorOffset = Offset.zero,
  });

  @override
  bool operator ==(Object other) =>
      other is OverlayAsset && other.assetPath == assetPath;

  @override
  int get hashCode => assetPath.hashCode;
}
