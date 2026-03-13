import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceBoxPainter extends CustomPainter {
  final List<Face> faces;
  final Size imageSize;
  final bool isFrontCamera;

  FaceBoxPainter({
    required this.faces,
    required this.imageSize,
    required this.isFrontCamera,
  });

  @override
  void paint(Canvas canvas, Size screenSize) {
    final paint = Paint()
      ..color = const Color(0xFF00FF88)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    for (final face in faces) {
      final rect = _scaleRect(
        rect: face.boundingBox,
        imageSize: imageSize,
        screenSize: screenSize,
        isFrontCamera: isFrontCamera,
      );
      // Draw rounded rectangle box
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        paint,
      );
    }
  }

  Rect _scaleRect({
    required Rect rect,
    required Size imageSize,
    required Size screenSize,
    required bool isFrontCamera,
  }) {
    final scaleX = screenSize.width / imageSize.width;
    final scaleY = screenSize.height / imageSize.height;

    // Mirror X for front camera
    double left = isFrontCamera
        ? screenSize.width - rect.right * scaleX
        : rect.left * scaleX;
    double right = isFrontCamera
        ? screenSize.width - rect.left * scaleX
        : rect.right * scaleX;

    return Rect.fromLTRB(
      left,
      rect.top * scaleY,
      right,
      rect.bottom * scaleY,
    );
  }

  @override
  bool shouldRepaint(FaceBoxPainter oldDelegate) =>
      oldDelegate.faces != faces;
}
