import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'face_overlay_method_channel.dart';

/// The interface that platform-specific implementations of `face_overlay` must extend.
abstract class FaceOverlayPlatform extends PlatformInterface {
  /// Constructs a FaceOverlayPlatform.
  FaceOverlayPlatform() : super(token: _token);

  static final Object _token = Object();

  static FaceOverlayPlatform _instance = MethodChannelFaceOverlay();

  /// The default instance of [FaceOverlayPlatform] to use.
  ///
  /// Defaults to [MethodChannelFaceOverlay].
  static FaceOverlayPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [FaceOverlayPlatform] when
  /// they register themselves.
  static set instance(FaceOverlayPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Returns the platform version string.
  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
