Pod::Spec.new do |s|
  s.name             = 'face_overlay'
  s.version          = '0.1.0'
  s.summary          = 'Real-time AR face overlay using MediaPipe Face Landmarker.'
  s.description      = <<-DESC
    Flutter plugin that opens the front camera via AVFoundation, runs Google
    MediaPipe Face Landmarker for 478-point facial landmark detection, and
    streams normalized landmark data to Flutter for CustomPainter-based AR
    overlays (glasses, hat, mask, and more).
  DESC
  s.homepage         = 'https://github.com/example/face_overlay'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Your Company' => 'email@example.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.platform         = :ios, '14.0'
  s.swift_version    = '5.9'

  s.dependency 'Flutter'
  s.dependency 'MediaPipeTasksVision', '~> 0.10.14'

  s.pod_target_xcconfig = {
    'DEFINES_MODULE'                        => 'YES',
    'EXCLUDED_ARCHS[sdk=iphonesimulator*]'  => 'i386',
  }

  # Uncomment to include privacy manifest:
  # s.resource_bundles = { 'face_overlay_privacy' => ['Resources/PrivacyInfo.xcprivacy'] }
end
