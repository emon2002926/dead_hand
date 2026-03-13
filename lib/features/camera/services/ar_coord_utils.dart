import 'package:flutter/animation.dart';

abstract final class ArCoordUtils {
  static Rect scaleRect({
    required Rect rect,
    required Size imageSize,
    required Size screenSize,
    required bool isFrontCamera,
  }) {
    final scaleX = screenSize.width / imageSize.width;
    final scaleY = screenSize.height / imageSize.height;

    final double left = isFrontCamera
        ? screenSize.width - rect.right * scaleX
        : rect.left * scaleX;
    final double right = isFrontCamera
        ? screenSize.width - rect.left * scaleX
        : rect.right * scaleX;

    return Rect.fromLTRB(left, rect.top * scaleY, right, rect.bottom * scaleY);
  }

  static Offset scalePoint({
    required Offset point,
    required Size imageSize,
    required Size screenSize,
    required bool isFrontCamera,
  }) {
    final scaleX = screenSize.width / imageSize.width;
    final scaleY = screenSize.height / imageSize.height;

    final double x = isFrontCamera
        ? screenSize.width - point.dx * scaleX
        : point.dx * scaleX;

    return Offset(x, point.dy * scaleY);
  }
}