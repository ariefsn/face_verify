import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

/// The [CameraView] widget is responsible for displaying the camera preview
/// using the provided [CameraController] and fitting it to the given [screenSize].
class CameraView extends StatelessWidget {
  ///  [CameraController] used to access the camera and display the camera preview.
  final CameraController cameraController;

  /// The [CameraView] widget is responsible for displaying the camera preview
  /// using the provided [CameraController] and fitting it to the given [screenSize].
  const CameraView({super.key, required this.cameraController});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: cameraController.value.aspectRatio,
      child: CameraPreview(cameraController),
    );
  }
}
