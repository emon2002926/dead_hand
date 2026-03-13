import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'ar_coord_utils.dart';

class ArFireOverlay extends StatefulWidget {
  final List<Face> faces;
  final Size imageSize;
  final bool isFrontCamera;
  final Size screenSize;

  const ArFireOverlay({
    super.key,
    required this.faces,
    required this.imageSize,
    required this.isFrontCamera,
    required this.screenSize,
  });

  @override
  State<ArFireOverlay> createState() => _ArFireOverlayState();
}

class _ArFireOverlayState extends State<ArFireOverlay>
    with SingleTickerProviderStateMixin {
  ui.FragmentProgram? _program;
  late final Ticker _ticker;
  double _time = 0.0;
  bool _shaderLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadShader();
    _ticker = createTicker((elapsed) {
      setState(() => _time = elapsed.inMilliseconds / 1000.0);
    })..start();
  }

  Future<void> _loadShader() async {
    try {
      final program =
      await ui.FragmentProgram.fromAsset('assets/shaders/fire.frag');
      if (mounted) {
        setState(() {
          _program = program;
          _shaderLoaded = true;
        });
      }
    } catch (e) {
      debugPrint('Fire shader load error: $e');
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  /// Picks the closest (largest bounding-box area = nearest) face only.
  /// Tracking multiple faces doubles/triples shader invocations per frame.
  Face? get _closestFace {
    if (widget.faces.isEmpty) return null;
    return widget.faces.reduce((a, b) =>
    a.boundingBox.width * a.boundingBox.height >
        b.boundingBox.width * b.boundingBox.height
        ? a
        : b);
  }

  @override
  Widget build(BuildContext context) {
    final face = _closestFace;
    if (!_shaderLoaded || _program == null || face == null) {
      return const SizedBox.shrink();
    }

    // RepaintBoundary keeps this animated layer from triggering repaints
    // on sibling widgets (camera preview, UI overlay, etc.) every tick.
    return RepaintBoundary(
      child: CustomPaint(
        painter: _FirePainter(
          program: _program!,
          face: face,
          time: _time,
          imageSize: widget.imageSize,
          isFrontCamera: widget.isFrontCamera,
          screenSize: widget.screenSize,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}


class _FirePainter extends CustomPainter {
  final ui.FragmentProgram program;
  final Face face;
  final double time;
  final Size imageSize;
  final bool isFrontCamera;
  final Size screenSize;

  _FirePainter({
    required this.program,
    required this.face,
    required this.time,
    required this.imageSize,
    required this.isFrontCamera,
    required this.screenSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = ArCoordUtils.scaleRect(
      rect: face.boundingBox,
      imageSize: imageSize,
      screenSize: screenSize,
      isFrontCamera: isFrontCamera,
    );

    // Crown fire — above head
    _drawFire(
      canvas: canvas, size: size,
      centerX: rect.center.dx, centerY: rect.top,
      fireWidth: rect.width * 1.4, fireHeight: rect.height * 1.1,
    );

    // Left cheek fire
    _drawFire(
      canvas: canvas, size: size,
      centerX: rect.left, centerY: rect.center.dy,
      fireWidth: rect.width * 0.4, fireHeight: rect.height * 0.7,
    );

    // Right cheek fire
    _drawFire(
      canvas: canvas, size: size,
      centerX: rect.right, centerY: rect.center.dy,
      fireWidth: rect.width * 0.4, fireHeight: rect.height * 0.7,
    );
  }

  void _drawFire({
    required Canvas canvas,
    required Size size,
    required double centerX,
    required double centerY,
    required double fireWidth,
    required double fireHeight,
  }) {
    final shader = program.fragmentShader()
      ..setFloat(0, time)
      ..setFloat(1, centerX)
      ..setFloat(2, centerY)
      ..setFloat(3, fireWidth)
      ..setFloat(4, fireHeight);

    final fireRect = Rect.fromCenter(
      center: Offset(centerX, centerY - fireHeight * 0.3),
      width: fireWidth * 1.5,
      height: fireHeight * 1.6,
    );

    canvas.drawRect(fireRect, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_FirePainter old) =>
      old.time != time ||
          old.face.boundingBox != face.boundingBox ||
          old.isFrontCamera != isFrontCamera;
}