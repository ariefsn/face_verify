import 'dart:developer';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:face_verify/src/data/models/recognition_model.dart';
import 'package:face_verify/src/data/models/user_model.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;

class PerformFaceRecognitionResult {
  final bool isRecognized;
  final List<UserModel> faces;

  PerformFaceRecognitionResult(
      {required this.isRecognized, required this.faces});
}

/// [RecognitionService] class is responsible for performing face recognition on the detected faces.
class RecognitionService {
  /// [threshold] The minimum distance between the face embeddings to be considered as a match. Default is 0.8.
  /// if the distance is less than the threshold, the face is recognized.
  /// decrease the threshold to increase the accuracy of the face recognition.
  final double threshold;

  /// [sensorOrientation] The orientation of the camera sensor.
  final int sensorOrientation;

  /// [users] A list of registered [UserModel] objects.
  final List<UserModel> users;

  /// [RecognitionService] class is responsible for performing face recognition on the detected faces.
  RecognitionService(
      {required this.rotationCompensation,
      required this.sensorOrientation,
      required this.users,
      this.threshold = 0.8}) {
    log('recognition service created');
  }

  /// [rotationCompensation] The rotation compensation to be applied to the image.
  int rotationCompensation;

  /// [isRecognized] A boolean value to check if the face is recognized.
  bool isRecognized = false;

  /// [recognitionModel] An instance of the [RecognitionModel] class.
  RecognitionModel recognitionModel = RecognitionModel();

  /// [recognizedUser] The user that is recognized.
  UserModel? recognizedUser;

  /// Performs face recognition on the provided image frames and detected faces.
  ///
  /// This method processes the provided image frames (either from the camera or a local image) and
  /// detected faces then performs face recognition to identify known users. It updates the
  /// `recognitions` set with the recognized users.
  ///
  /// - Parameters:
  ///   - cameraImageFrame: The [CameraImage] to be processed (if provided).
  ///   - localImageFrame: The [img.Image] to be processed (if provided).
  ///   - faces: A list of detected [Face] objects.
  ///   - recognitions: A set of [UserModel] objects to be updated with recognized users.
  /// - Returns: A boolean value indicating whether any faces were recognized.
  PerformFaceRecognitionResult performFaceRecognition({
    CameraImage? cameraImageFrame,
    img.Image? localImageFrame,
    required List<Face> faces,
    required Set<UserModel> recognitions,
  }) {
    recognitions.clear();
    img.Image? image;
    if (cameraImageFrame != null) {
      //convert CameraImage to Image and rotate it so that our frame will be in a portrait
      image = Platform.isIOS
          ? _convertBGRA8888ToImage(cameraImageFrame) as img.Image?
          : _convertNV21(cameraImageFrame);

      if (Platform.isIOS) {
        image = img.copyRotate(image!, angle: sensorOrientation);
      } else if (Platform.isAndroid) {
        rotationCompensation = (sensorOrientation + rotationCompensation) % 360;

        image = img.copyRotate(image!, angle: rotationCompensation);
      }
    } else if (localImageFrame != null) {
      image = localImageFrame;
    }

    img.Image? croppedFace;

    final List<UserModel> userFaces = [];

    isRecognized = false;

    for (Face face in faces) {
      Rect faceRect = face.boundingBox;
      //crop face
      // croppedFace = _cropFaces(image: image!, faceRect: faceRect);
      croppedFace =
          RecognitionService.cropAndAlignFace(image: image!, face: face);

      //pass cropped face to face recognition model
      recognizedUser = recognitionModel.recognize(
        users: users,
        croppedFace: croppedFace,
        location: faceRect,
        face: face,
        threshold: threshold,
      );

      // if ((recognizedUser?.name ?? "") == "") {
      //   userFaces
      //       .add(UserModel(name: "", id: -1, embeddings: [], distance: -5));
      //   continue;
      // }
      final isRecognizedUser =
          recognizedUser!.distance < threshold && recognizedUser!.distance >= 0;
      if (isRecognizedUser) {
        recognitions.add(recognizedUser!);
        userFaces.add(recognizedUser!.copyWith(face: face));
        log('Face Recognized !');
        isRecognized = true;
      } else {
        userFaces.add(recognizedUser!.copyWith(name: "", face: face));
      }
    }

    return PerformFaceRecognitionResult(
      isRecognized: isRecognized,
      faces: userFaces,
    );
  }

  img.Image _cropFaces({required img.Image image, required Rect faceRect}) {
    return img.copyCrop(image,
        x: faceRect.left.toInt(),
        y: faceRect.top.toInt(),
        width: faceRect.width.toInt(),
        height: faceRect.height.toInt());
  }

  static img.Image cropAndAlignFace({
    required img.Image image,
    required Face face,
  }) {
    // Flip jika kamera depan iOS
    if (Platform.isIOS) {
      image = img.flipHorizontal(image);

      // Mirror juga posisi landmark manual
      final width = image.width;
      final mirroredLandmarks = <FaceLandmarkType, FaceLandmark>{};
      face.landmarks.forEach((type, landmark) {
        final newX = width - (landmark?.position.x ?? 0);
        final newY = landmark?.position.y.toInt() ?? 0;
        mirroredLandmarks[type] =
            FaceLandmark(type: type, position: math.Point(newX, newY));
      });

      face = Face(
          contours: face.contours,
          boundingBox: face.boundingBox,
          landmarks: mirroredLandmarks,
          headEulerAngleX: face.headEulerAngleX,
          headEulerAngleY: face.headEulerAngleY,
          headEulerAngleZ: face.headEulerAngleZ,
          leftEyeOpenProbability: face.leftEyeOpenProbability,
          rightEyeOpenProbability: face.rightEyeOpenProbability,
          smilingProbability: face.smilingProbability,
          trackingId: face.trackingId);
    }

    final leftEye = face.landmarks[FaceLandmarkType.leftEye]?.position;
    final rightEye = face.landmarks[FaceLandmarkType.rightEye]?.position;

    if (leftEye == null || rightEye == null) {
      // fallback: crop biasa
      final rect = face.boundingBox;
      return img.copyResize(
        img.copyCrop(
          image,
          x: rect.left.toInt().clamp(0, image.width - 1),
          y: rect.top.toInt().clamp(0, image.height - 1),
          width: rect.width.toInt().clamp(1, image.width),
          height: rect.height.toInt().clamp(1, image.height),
        ),
        width: 160,
        height: 160,
      );
    }

    final dx = rightEye.x - leftEye.x;
    final dy = rightEye.y - leftEye.y;
    final angle = math.atan2(dy, dx) * 180 / math.pi;

    final rotated = img.copyRotate(image, angle: -angle);

    // center of face between eyes
    final centerX = (leftEye.x + rightEye.x) / 2;
    final centerY = (leftEye.y + rightEye.y) / 2;

    // crop square area around center
    const cropSize = 160;
    final x =
        (centerX - cropSize / 2).round().clamp(0, rotated.width - cropSize);
    final y =
        (centerY - cropSize / 2).round().clamp(0, rotated.height - cropSize);

    final cropped =
        img.copyCrop(rotated, x: x, y: y, height: cropSize, width: cropSize);
    return img.copyResize(cropped, width: 160, height: 160);
  }

  img.Image _convertBGRA8888ToImage(CameraImage cameraImage) {
    final plane = cameraImage.planes[0];
    var iosBytesOffset = 28;
    return img.Image.fromBytes(
      width: cameraImage.width,
      height: cameraImage.height,
      bytes: plane.bytes.buffer,
      rowStride: plane.bytesPerRow,
      bytesOffset: iosBytesOffset,
      order: img.ChannelOrder.bgra,
    );
  }

  img.Image _convertNV21(CameraImage image) {
    final width = image.width.toInt();
    final height = image.height.toInt();

    Uint8List yuv420sp = image.planes[0].bytes;

    final outImg = img.Image(height: height, width: width);
    final int frameSize = width * height;

    for (int j = 0, yp = 0; j < height; j++) {
      int uvp = frameSize + (j >> 1) * width, u = 0, v = 0;
      for (int i = 0; i < width; i++, yp++) {
        int y = (0xff & yuv420sp[yp]) - 16;
        if (y < 0) y = 0;
        if ((i & 1) == 0 && (uvp + 1 < yuv420sp.length)) {
          v = (0xff & yuv420sp[uvp++]) - 128;
          u = (0xff & yuv420sp[uvp++]) - 128;
        }
        int y1192 = 1192 * y;
        int r = (y1192 + 1634 * v);
        int g = (y1192 - 833 * v - 400 * u);
        int b = (y1192 + 2066 * u);

        if (r < 0) {
          r = 0;
        } else if (r > 262143) {
          r = 262143;
        }

        if (g < 0) {
          g = 0;
        } else if (g > 262143) {
          g = 262143;
        }
        if (b < 0) {
          b = 0;
        } else if (b > 262143) {
          b = 262143;
        }

        outImg.setPixelRgb(i, j, ((r << 6) & 0xff0000) >> 16,
            ((g >> 2) & 0xff00) >> 8, (b >> 10) & 0xff);
      }
    }
    return outImg;
  }

  dispose() {
    recognitionModel.close();
  }
}
