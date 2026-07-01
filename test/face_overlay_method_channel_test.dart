import 'package:face_overlay/face_overlay.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = MethodChannel('face_overlay');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, (call) async {
      if (call.method == 'initialize') {
        return {'textureId': 1, 'imageWidth': 480, 'imageHeight': 640};
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, null);
  });

  test('initialize returns textureId and image dimensions', () async {
    final ctrl = FaceOverlayController(
      overlays: const [],
    );
    await ctrl.initialize();
    expect(ctrl.isInitialized, true);
    expect(ctrl.textureId, 1);
    expect(ctrl.imageSize, const Size(480, 640));
    ctrl.dispose();
  });
}
