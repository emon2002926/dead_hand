import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_selfie_segmentation/google_mlkit_selfie_segmentation.dart';

class ArSkullOverlay extends StatefulWidget {
  final List<Face> faces;
  final SegmentationMask? mask;
  final Size imageSize;
  final bool isFrontCamera;
  final Size screenSize;

  const ArSkullOverlay({
    super.key,
    required this.faces,
    required this.mask,
    required this.imageSize,
    required this.isFrontCamera,
    required this.screenSize,
  });

  @override
  State<ArSkullOverlay> createState() => _ArSkullOverlayState();
}

class _ArSkullOverlayState extends State<ArSkullOverlay> {
  ui.Image? _skullImage;

  @override
  void initState() {
    super.initState();
    _loadSkull();
  }

  Future<void> _loadSkull() async {
    try {
      final data = await rootBundle.load('assets/effects/skull.png');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      if (mounted) {
        setState(() => _skullImage = frame.image); // triggers repaint
      }
    } catch (e) {
      debugPrint('Skull load error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.faces.isEmpty || _skullImage == null) {
      return const SizedBox.shrink();
    }

    return CustomPaint(
      painter: _SkullPainter(
        faces: widget.faces,
        mask: widget.mask,
        imageSize: widget.imageSize,
        isFrontCamera: widget.isFrontCamera,
        screenSize: widget.screenSize,
        skullImage: _skullImage!,
      ),
      child: const SizedBox.expand(),
    );
  }
}

// ─── Painter ──────────────────────────────────────────────────────────────────

class _SkullPainter extends CustomPainter {
  final List<Face> faces;
  final SegmentationMask? mask;
  final Size imageSize;
  final bool isFrontCamera;
  final Size screenSize;
  final ui.Image skullImage;

  _SkullPainter({
    required this.faces,
    required this.mask,
    required this.imageSize,
    required this.isFrontCamera,
    required this.screenSize,
    required this.skullImage,
  });

  // ── Paint ───────────────────────────────────────────────────────────────────

  @override
  void paint(Canvas canvas, Size size) {
    // Step 1 — Darken real face pixels so skull looks like it IS the face
    _applySegmentationDarkening(canvas, size);

    // Step 2 — Draw skull + eye glow for each detected face
    for (final face in faces) {
      _drawSkull(canvas, face);
      _drawEyeGlow(canvas, face);
    }
  }

  // ── Skull ───────────────────────────────────────────────────────────────────

  void _drawSkull(Canvas canvas, Face face) {
    final rect = _scaleRect(face.boundingBox);
    final center = rect.center;

    // Head rotation angles from ML Kit
    final double rotZ = (face.headEulerAngleZ ?? 0) * (pi / 180);
    final double rotY = (face.headEulerAngleY ?? 0);

    // Perspective shrink when head turns sideways
    final double perspectiveScale =
        1.0 - (rotY.abs() / 180).clamp(0.0, 0.45);

    final skullRect = Rect.fromCenter(
      center: center,
      width: rect.width * 1.15 * perspectiveScale,
      height: rect.height * 1.25,
    );

    // Rotate canvas to match head tilt
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotZ);
    canvas.translate(-center.dx, -center.dy);

    canvas.drawImageRect(
      skullImage,
      Rect.fromLTWH(
        0, 0,
        skullImage.width.toDouble(),
        skullImage.height.toDouble(),
      ),
      skullRect,
      Paint()
        ..filterQuality = FilterQuality.high
        ..color = Colors.white.withOpacity(0.82),
    );

    canvas.restore();
  }

  // ── Eye glow ────────────────────────────────────────────────────────────────

  void _drawEyeGlow(Canvas canvas, Face face) {
    final leftEye = face.landmarks[FaceLandmarkType.leftEye];
    final rightEye = face.landmarks[FaceLandmarkType.rightEye];

    final double rotZ = (face.headEulerAngleZ ?? 0) * (pi / 180);
    final faceCenter = _scaleRect(face.boundingBox).center;
    final double cosZ = cos(rotZ);
    final double sinZ = sin(rotZ);

    for (final eye in [leftEye, rightEye]) {
      if (eye == null) continue;

      Offset pos = _scalePoint(
        Offset(eye.position.x.toDouble(), eye.position.y.toDouble()),
      );

      // Rotate eye position to match skull rotation
      final double dx = pos.dx - faceCenter.dx;
      final double dy = pos.dy - faceCenter.dy;
      pos = Offset(
        faceCenter.dx + dx * cosZ - dy * sinZ,
        faceCenter.dy + dx * sinZ + dy * cosZ,
      );

      // Outer ambient glow
      canvas.drawCircle(
        pos, 22,
        Paint()
          ..color = const Color(0xFFFF4500).withOpacity(0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );

      // Inner bright core
      canvas.drawCircle(
        pos, 9,
        Paint()
          ..color = const Color(0xFFFF7700).withOpacity(0.95)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
  }

  // ── Segmentation darkening ──────────────────────────────────────────────────

  void _applySegmentationDarkening(Canvas canvas, Size size) {
    if (mask == null) return;
    final confidences = mask!.confidences;
    if (confidences == null) return;

    final int maskWidth = mask!.width;
    final int maskHeight = mask!.height;
    final double scaleX = size.width / maskWidth;
    final double scaleY = size.height / maskHeight;

    for (int y = 0; y < maskHeight; y += 3) {
      for (int x = 0; x < maskWidth; x += 3) {
        final double confidence = confidences[y * maskWidth + x];
        if (confidence > 0.7) {
          canvas.drawRect(
            Rect.fromLTWH(x * scaleX, y * scaleY, scaleX * 3, scaleY * 3),
            Paint()
              ..color = Colors.black.withOpacity(confidence * 0.6)
              ..blendMode = BlendMode.srcOver,
          );
        }
      }
    }
  }

  // ── Coordinate helpers ──────────────────────────────────────────────────────

  Rect _scaleRect(Rect rect) {
    final double scaleX = screenSize.width / imageSize.width;
    final double scaleY = screenSize.height / imageSize.height;

    final double left = isFrontCamera
        ? screenSize.width - rect.right * scaleX
        : rect.left * scaleX;
    final double right = isFrontCamera
        ? screenSize.width - rect.left * scaleX
        : rect.right * scaleX;

    return Rect.fromLTRB(left, rect.top * scaleY, right, rect.bottom * scaleY);
  }

  Offset _scalePoint(Offset point) {
    final double scaleX = screenSize.width / imageSize.width;
    final double scaleY = screenSize.height / imageSize.height;

    final double x = isFrontCamera
        ? screenSize.width - point.dx * scaleX
        : point.dx * scaleX;

    return Offset(x, point.dy * scaleY);
  }

  @override
  bool shouldRepaint(_SkullPainter old) =>
      old.faces != faces ||
          old.mask != mask ||
          old.skullImage != skullImage;
}