import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:face_overlay/face_overlay.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('FaceOverlayController can be constructed', (tester) async {
    final controller = FaceOverlayController(
      config: const FaceOverlayConfig(),
      overlays: const [],
    );
    expect(controller.isInitialized, false);
    expect(controller.error, isNull);
    controller.dispose();
  });
}
