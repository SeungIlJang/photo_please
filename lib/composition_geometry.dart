import 'dart:math' as math;
import 'dart:ui';

/// The same frame is used by the editor and both camera stages.
/// Its long edge follows device orientation; the camera image is center-cropped.
double compositionAspect({required bool portrait}) => portrait ? 3 / 4 : 4 / 3;

/// Converts a point in a BoxFit.cover viewport to a point in the uncropped
/// camera preview. CameraController.setFocusPoint expects this source space.
Offset coverPointToSource(Offset point, Size viewport, Size source) {
  final scale = math.max(
    viewport.width / source.width,
    viewport.height / source.height,
  );
  final displayedWidth = source.width * scale;
  final displayedHeight = source.height * scale;
  final leftCrop = (displayedWidth - viewport.width) / 2;
  final topCrop = (displayedHeight - viewport.height) / 2;
  return Offset(
    ((point.dx + leftCrop) / displayedWidth).clamp(0.0, 1.0),
    ((point.dy + topCrop) / displayedHeight).clamp(0.0, 1.0),
  );
}
