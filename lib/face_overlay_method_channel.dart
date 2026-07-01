import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'face_overlay_platform_interface.dart';

/// An implementation of [FaceOverlayPlatform] that uses method channels.
class MethodChannelFaceOverlay extends FaceOverlayPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('face_overlay');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>('getPlatformVersion');
    return version;
  }
}
