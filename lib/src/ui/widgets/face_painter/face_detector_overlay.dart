import 'package:camera/camera.dart';
import 'package:face_verify/face_verify.dart';
import 'package:face_verify/src/data/models/types.dart';
import 'package:face_verify/src/ui/widgets/face_painter/face_detector_painter.dart';
import 'package:flutter/material.dart';

/// [FaceDetectorOverlay] widget is responsible for drawing an overlay around the detected faces.
class FaceDetectorOverlay extends StatelessWidget {
  /// [FaceDetectorOverlay] widget is responsible for drawing an overlay around the detected faces.
  const FaceDetectorOverlay({
    super.key,
    required this.faces,
    required this.cameraController,
    required this.screenSize,
    required this.faceOverlayShapeType,
    this.customFaceOverlayShape,
    this.flipped = false,
    this.nameBuilder,
    required this.threshold,
  });

  final CameraController cameraController;
  final Size screenSize;
  final List<UserModel> faces;
  final FaceOverlayShapeType faceOverlayShapeType;
  final FaceOverlayShape? customFaceOverlayShape;
  final bool flipped;
  final FNameBuilder? nameBuilder;
  final double threshold;

  @override
  Widget build(BuildContext context) {
    if (!cameraController.value.isInitialized) {
      return const SizedBox();
    } else {
      final Size imageSize = Size(
        cameraController.value.previewSize!.height,
        cameraController.value.previewSize!.width,
      );

      return Positioned(
          top: 0.0,
          left: 0.0,
          width: screenSize.width,
          height: screenSize.height,
          child: CustomPaint(
            painter: FaceDetectorPainter(
              absoluteImageSize: imageSize,
              faces: faces,
              cameraDirection: cameraController.description.lensDirection,
              faceOverlayShapeType: faceOverlayShapeType,
              customFaceOverlayShape: customFaceOverlayShape,
              flipped: flipped,
              nameBuilder: nameBuilder,
              threshold: threshold,
            ),
          ));
    }
  }
}
