import 'package:flutter/material.dart';

import 'face_overlay_controller.dart';
import 'face_painter.dart';

/// Renders the camera preview and all configured AR overlays.
///
/// Place this widget where you want the camera view. It fills its parent.
///
/// ```dart
/// FaceOverlayView(
///   controller: _controller,
///   isFrontCamera: true,
/// )
/// ```
///
/// The widget re-paints automatically whenever [FaceOverlayController] emits
/// new landmark data, so there is no need to call [setState] manually.
class FaceOverlayView extends StatelessWidget {
  /// The controller that manages the camera session and landmark data.
  final FaceOverlayController controller;

  /// Must match the camera direction used by the native side (default: front).
  /// Flips the x-axis of landmark coordinates so overlays appear correctly
  /// on a mirrored front-camera preview.
  final bool isFrontCamera;

  /// Draws all 478 landmarks as dots — useful for debugging overlay alignment.
  final bool debugLandmarks;

  /// Shown while the controller is initializing.
  final Widget? loadingWidget;

  /// Shown when the controller reports an error.
  final Widget Function(BuildContext context, String error)? errorBuilder;

  /// Creates a [FaceOverlayView].
  const FaceOverlayView({
    super.key,
    required this.controller,
    this.isFrontCamera = false,
    this.debugLandmarks = false,
    this.loadingWidget,
    this.errorBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.error != null) {
          return errorBuilder?.call(context, controller.error!) ??
              _DefaultError(message: controller.error!);
        }

        if (!controller.isInitialized || controller.textureId == null) {
          return loadingWidget ??
              const ColoredBox(
                color: Colors.black,
                child: Center(child: CircularProgressIndicator()),
              );
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            // Native camera frames rendered via Flutter's texture mechanism
            Texture(textureId: controller.textureId!),

            // AR overlay — only repainted when landmarks change
            if (controller.lastResult.isNotEmpty)
              CustomPaint(
                painter: FacePainter(
                  result: controller.lastResult,
                  overlays: controller.overlays,
                  images: controller.loadedImages,
                  isFrontCamera: isFrontCamera,
                  debugLandmarks: debugLandmarks,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _DefaultError extends StatelessWidget {
  final String message;
  const _DefaultError({required this.message});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
