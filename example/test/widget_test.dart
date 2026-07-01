import 'package:flutter_test/flutter_test.dart';

import 'package:face_overlay_example/main.dart';

void main() {
  testWidgets('App renders without crashing', (tester) async {
    await tester.pumpWidget(const FaceOverlayExampleApp());
    // Camera and permissions require a real device; just verify the widget tree builds.
    expect(find.byType(FaceOverlayExampleApp), findsOneWidget);
  });
}
