import 'package:face_overlay/face_overlay.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FaceOverlayController', () {
    test('starts uninitialized with no error', () {
      final ctrl = FaceOverlayController(
        overlays: const [],
      );
      expect(ctrl.isInitialized, false);
      expect(ctrl.error, isNull);
      expect(ctrl.textureId, isNull);
      ctrl.dispose();
    });

    test('default modelAssetPath points to plugin-bundled model', () {
      const config = FaceOverlayConfig();
      expect(config.modelAssetPath, 'packages/face_overlay/assets/face_landmarker.task');
    });

    test('lastResult is empty before initialization', () {
      final ctrl = FaceOverlayController(
        overlays: const [],
      );
      expect(ctrl.lastResult.isEmpty, true);
      expect(ctrl.lastResult.faceCount, 0);
      ctrl.dispose();
    });
  });

  group('FaceLandmarkResult', () {
    test('empty result reports zero faces', () {
      expect(FaceLandmarkResult.empty.isEmpty, true);
      expect(FaceLandmarkResult.empty.faceCount, 0);
    });
  });

  group('LandmarkPoint', () {
    test('toOffset scales correctly', () {
      const pt = LandmarkPoint(0.5, 0.25, 0.0);
      final offset = pt.toOffset(const Size(200, 400));
      expect(offset.dx, 100.0);
      expect(offset.dy, 100.0);
    });

    test('toOffset mirrors x for front camera', () {
      const pt = LandmarkPoint(0.3, 0.5, 0.0);
      final offset = pt.toOffset(const Size(200, 200), mirrorX: true);
      expect(offset.dx, 140.0); // (1 - 0.3) * 200
    });
  });

  group('OverlayAsset', () {
    test('equality is based on assetPath', () {
      const a = OverlayAsset(assetPath: 'assets/overlay.png');
      const b = OverlayAsset(assetPath: 'assets/overlay.png');
      expect(a, equals(b));
    });
  });
}
