import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'face_landmarks.dart';
import 'overlay_config.dart';

/// Configuration for the MediaPipe Face Landmarker.
@immutable
class FaceOverlayConfig {
  /// Path to the `face_landmarker.task` model file declared in pubspec assets.
  ///
  /// Download from:
  /// https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/latest/face_landmarker.task
  final String modelAssetPath;

  /// Maximum number of faces to detect simultaneously.
  final int maxFaces;

  /// Minimum confidence score for the face detection model to be considered successful.
  final double minFaceDetectionConfidence;

  /// Minimum confidence score for the face presence model to be considered successful.
  final double minFacePresenceConfidence;

  /// Minimum confidence score for the face tracking model to be considered successful.
  final double minTrackingConfidence;

  /// Creates a [FaceOverlayConfig].
  ///
  /// All parameters have sensible defaults. The bundled model is used unless
  /// [modelAssetPath] is overridden with a custom asset path.
  const FaceOverlayConfig({
    this.modelAssetPath = 'packages/face_overlay/assets/face_landmarker.task',
    this.maxFaces = 1,
    this.minFaceDetectionConfidence = 0.5,
    this.minFacePresenceConfidence = 0.5,
    this.minTrackingConfidence = 0.5,
  });
}

/// Controls a native camera + MediaPipe Face Landmarker session.
///
/// Typical usage:
/// ```dart
/// final controller = FaceOverlayController(
///   config: const FaceOverlayConfig(modelAssetPath: 'assets/face_landmarker.task'),
///   overlays: [const OverlayAsset(assetPath: 'assets/glasses.png')],
/// );
/// await controller.initialize();
/// // Pass to FaceOverlayView — dispose when done.
/// ```
class FaceOverlayController extends ChangeNotifier {
  static const _method = MethodChannel('face_overlay');
  static const _events = EventChannel('face_overlay/landmarks');

  /// Configuration for the MediaPipe Face Landmarker.
  final FaceOverlayConfig config;

  /// PNG overlays to render on each detected face.
  final List<OverlayAsset> overlays;

  // ── State ────────────────────────────────────────────────────────────────

  int?   _textureId;
  Size   _imageSize = Size.zero;
  bool   _isInitialized = false;
  String? _error;

  FaceLandmarkResult _lastResult = FaceLandmarkResult.empty;
  StreamSubscription<dynamic>? _eventSub;
  final _streamController = StreamController<FaceLandmarkResult>.broadcast();

  /// Stores pre-decoded [ui.Image] objects keyed by [OverlayAsset.assetPath].
  final Map<String, ui.Image> _images = {};

  // ── Public getters ────────────────────────────────────────────────────────

  /// Flutter texture ID returned by the native camera.
  /// Use with `Texture(textureId: controller.textureId!)`.
  int? get textureId => _textureId;

  /// Dimensions of the camera image stream.
  Size get imageSize => _imageSize;

  /// Whether [initialize] has completed successfully.
  bool    get isInitialized => _isInitialized;

  /// The last error message, or `null` if no error has occurred.
  String? get error         => _error;

  /// The most recent landmark frame (empty if no face detected yet).
  FaceLandmarkResult get lastResult => _lastResult;

  /// Broadcast stream of landmark frames. Useful when you prefer streams
  /// over [addListener].
  Stream<FaceLandmarkResult> get landmarkStream => _streamController.stream;

  /// Pre-loaded overlay images for use by [FacePainter].
  Map<String, ui.Image> get loadedImages => Map.unmodifiable(_images);

  // ── Constructor ───────────────────────────────────────────────────────────

  /// Creates a [FaceOverlayController].
  ///
  /// Call [initialize] after construction to start the camera and face landmarker.
  FaceOverlayController({
    this.config = const FaceOverlayConfig(),
    required this.overlays,
  });

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  /// Initializes the native camera and face landmarker, then starts streaming.
  ///
  /// Loads overlay images from assets concurrently before starting the camera.
  /// Throws a [PlatformException] on native-side failures (e.g. missing model).
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await Future.wait(overlays.map(_preloadImage));

      final reply = await _method.invokeMapMethod<String, dynamic>(
        'initialize',
        {
          'modelAssetPath':              config.modelAssetPath,
          'maxFaces':                    config.maxFaces,
          'minFaceDetectionConfidence':  config.minFaceDetectionConfidence,
          'minFacePresenceConfidence':   config.minFacePresenceConfidence,
          'minTrackingConfidence':       config.minTrackingConfidence,
        },
      );

      if (reply == null) throw StateError('initialize returned null');

      _textureId = reply['textureId'] as int;
      _imageSize = Size(
        (reply['imageWidth']  as num).toDouble(),
        (reply['imageHeight'] as num).toDouble(),
      );

      _eventSub = _events.receiveBroadcastStream().listen(
        _onEvent,
        onError: _onEventError,
        cancelOnError: false,
      );

      _isInitialized = true;
      notifyListeners();
    } on PlatformException catch (e) {
      _error = '${e.code}: ${e.message}';
      notifyListeners();
      rethrow;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  Future<void> _preloadImage(OverlayAsset asset) async {
    try {
      final bytes = await rootBundle.load(asset.assetPath);
      final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      _images[asset.assetPath] = frame.image;
    } catch (e) {
      debugPrint('FaceOverlayController: failed to load "${asset.assetPath}": $e');
    }
  }

  void _onEvent(dynamic raw) {
    if (raw == null) return;
    final map  = raw as Map<Object?, Object?>;
    final rawFaces = (map['faces'] as List<Object?>?) ?? [];
    final imgW = (map['imageWidth']  as num?)?.toDouble() ?? _imageSize.width;
    final imgH = (map['imageHeight'] as num?)?.toDouble() ?? _imageSize.height;

    final faces = rawFaces.map((f) {
      final fm   = f as Map<Object?, Object?>;
      final lmRaw = fm['landmarks'] as List<Object?>;
      final lms  = lmRaw
          .map((pt) => LandmarkPoint.fromList(pt as List<Object?>))
          .toList(growable: false);
      return FaceData(landmarks: lms);
    }).toList(growable: false);

    _lastResult = FaceLandmarkResult(
      faces: faces,
      imageSize: Size(imgW, imgH),
    );
    _streamController.add(_lastResult);
    notifyListeners();
  }

  void _onEventError(Object error) {
    _error = error.toString();
    notifyListeners();
  }

  // ── Dispose ───────────────────────────────────────────────────────────────

  @override
  void dispose() {
    _eventSub?.cancel();
    _streamController.close();
    for (final img in _images.values) {
      img.dispose();
    }
    _images.clear();
    _isInitialized = false;
    _method.invokeMethod<void>('dispose').ignore();
    super.dispose();
  }
}
