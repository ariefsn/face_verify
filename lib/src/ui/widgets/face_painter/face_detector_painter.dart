import 'package:camera/camera.dart';
import 'package:face_verify/face_verify.dart';
import 'package:face_verify/src/data/models/types.dart';
import 'package:face_verify/src/ui/widgets/face_painter/face_overlay_oval.dart';
import 'package:face_verify/src/ui/widgets/face_painter/face_overlay_rectangle.dart';
import 'package:flutter/material.dart';

/// A custom painter that draws an overlay on the canvas
/// around the detected faces. It adjusts the coordinates based on the camera direction
/// and scales the bounding boxes to fit the canvas size.
class FaceDetectorPainter extends CustomPainter {
  /// A custom painter that draws an overlay on the canvas
  /// around the detected faces. It adjusts the coordinates based on the camera direction
  /// and scales the bounding boxes to fit the canvas size.
  FaceDetectorPainter({
    required this.absoluteImageSize,
    required this.faces,
    required this.cameraDirection,
    required this.faceOverlayShapeType,
    this.customFaceOverlayShape,
    this.flipped = false,
    this.nameBuilder,
    required this.threshold,
  });

  final Size absoluteImageSize;
  final bool flipped;
  final FNameBuilder? nameBuilder;
  final double threshold;

  CameraLensDirection cameraDirection;

  final List<UserModel> faces;

  final FaceOverlayShape? customFaceOverlayShape;
  final FaceOverlayShapeType faceOverlayShapeType;

  @override
  void paint(Canvas canvas, Size size) {
    final double scaleX = size.width / absoluteImageSize.width;
    final double scaleY = size.height / absoluteImageSize.height;

    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = Colors.green;

    for (UserModel userFace in faces) {
      // Draw red circles if face not fully inside
      // final face = userFace.face!;
      // face.headEulerAngleY! > 10 ||
      //     face.headEulerAngleY! < -10
      if (userFace.distance > threshold) {
        paint.color = Colors.red;
      } else {
        paint.color = Colors.green;
      }

      switch (faceOverlayShapeType) {
        case FaceOverlayShapeType.rectangle:
          drawShape(
            FaceOverlayRectangleShape(),
            userFace,
            scaleX,
            scaleY,
            canvas,
            paint,
            nameBuilder: nameBuilder,
          );
        case FaceOverlayShapeType.oval:
          drawShape(
            FaceOverlayOvalShape(),
            userFace,
            scaleX,
            scaleY,
            canvas,
            paint,
            nameBuilder: nameBuilder,
          );

        case FaceOverlayShapeType.custom:
          if (customFaceOverlayShape != null) {
            drawShape(
              customFaceOverlayShape!,
              userFace,
              scaleX,
              scaleY,
              canvas,
              paint,
              nameBuilder: nameBuilder,
            );
          }
        case FaceOverlayShapeType.none:
          break;
      }
    }
  }

  drawShape(FaceOverlayShape faceOverlayShape, UserModel user, double scaleX,
      double scaleY, Canvas canvas, Paint paint,
      {FNameBuilder? nameBuilder}) {
    // Calculate the adjusted rectangle for the face

    final Rect rect = faceOverlayShape.calculateAdjustedRect(
      face: user.face!,
      absoluteImageSize: absoluteImageSize,
      scaleX: scaleX,
      scaleY: scaleY,
      cameraDirection: cameraDirection,
      flipped: flipped,
    );
    // Draw the custom shape

    faceOverlayShape.draw(canvas, paint, rect);

    // Draw Name
    TextSpan faceName = TextSpan(
      text: nameBuilder != null ? nameBuilder(user) : user.name,
      style: TextStyle(
        backgroundColor: paint.color,
        color: Colors.white,
        // fontSize:
        //     (flipped ? (rect.left - rect.right) : (rect.right - rect.left)) /
        //         10,
        fontSize: 14,
        fontWeight: FontWeight.bold,
      ),
    );
    TextPainter tpName = TextPainter(
      text: faceName,
      textAlign: TextAlign.left,
      textDirection: TextDirection.ltr,
    );
    tpName.layout();

    if (flipped) {
      // final Offset textPos =
      //     Offset(flipped ? rect.right : rect.left, rect.top - tpName.height);
      // final dx = textPos.dx;
      // final dy = textPos.dy;
      // canvas.save();
      // canvas.translate(dx + tpName.width / 2, dy);
      // canvas.scale(-1, 1); // unflip horizontal
      // canvas.translate(-tpName.width / 2, 0);
      tpName.paint(
        canvas,
        Offset.zero,
        // Offset(
        //   rect.left,
        //   rect.top,
        // ),
      );
      // canvas.restore();
    } else {
      tpName.paint(
        canvas,
        // Offset.zero,
        Offset(
          rect.left,
          rect.top,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(FaceDetectorPainter oldDelegate) {
    return true;
  }
}

enum FaceOverlayShapeType { none, rectangle, oval, custom }
