import 'package:dead_hand/core/widgets/text/app_text.dart';
import 'package:dead_hand/features/camera/controllers/ar_studio_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
class ArStudioPage extends StatelessWidget {
  ArStudioPage({super.key});

  final ArStudioController controller = Get.put(ArStudioController());

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    double r(double v) => sw * (v / 375);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── 1. Camera preview ──────────────────────────────────────────────
          Obx(() {
            if (controller.cameraError.value.isNotEmpty) {
              return _CameraErrorView(
                message: controller.cameraError.value,
                onRetry: controller.initCamera,
                r: r,
              );
            }

            if (!controller.isCameraReady.value ||
                controller.cameraController == null) {
              return _CameraLoadingView(r: r);
            }
            return SizedBox.expand(
              child: CameraPreview(controller.cameraController!),
            );
          }),

          // ── 2. White flash on capture ──────────────────────────────────────
          Obx(() => IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 40),
              opacity: controller.isCapturing.value ? 1.0 : 0.0,
              child: Container(color: Colors.white),
            ),
          )),





          Obx(() {
            final isReady = controller.isCameraReady.value &&
                controller.cameraController != null;
            if (!isReady) return const SizedBox.shrink();

            // Show face boxes only in Face mode
            if (controller.selectedCategory.value == 'Face' &&
                controller.detectedFaces.isNotEmpty) {
              return CustomPaint(
                painter: FaceBoxPainter(
                  faces: controller.detectedFaces,
                  imageSize: Size(
                    controller.cameraController!.value.previewSize!.height,
                    controller.cameraController!.value.previewSize!.width,
                  ),
                  isFrontCamera: controller.isFrontCamera.value,
                ),
                child: const SizedBox.expand(),
              );
            }

            return const SizedBox.shrink();
          }),


          // ── 3. UI overlay ──────────────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                _TopBar(controller: controller, r: r),
                const Spacer(),
                _BottomPanel(controller: controller, r: r),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
// ─── Camera States ────────────────────────────────────────────────────────────

// ADD this entire class at the bottom of ar_studio_page.dart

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
class _CameraLoadingView extends StatelessWidget {
  final double Function(double) r;
  const _CameraLoadingView({required this.r});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0A0A0A),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: r(28),
              height: r(28),
              child: const CircularProgressIndicator(
                color: Colors.white30,
                strokeWidth: 2,
              ),
            ),
            SizedBox(height: r(14)),
            AppText(
              data: 'Starting camera...',
                color: Colors.white30,
                fontSize: r(13),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final double Function(double) r;
  const _CameraErrorView({
    required this.message,
    required this.onRetry,
    required this.r,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0A0A0A),
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: r(40)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.camera_alt_outlined,
                  color: Colors.white24, size: r(48)),
              SizedBox(height: r(16)),
              AppText(
                data: message,
                textAlign: TextAlign.center,
               color: Colors.white38, fontSize: r(13),
              ),
              SizedBox(height: r(20)),
              GestureDetector(
                onTap: onRetry,
                child: Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: r(24), vertical: r(10)),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white24),
                    borderRadius: BorderRadius.circular(r(20)),
                  ),
                  child: AppText(
                    data: 'Retry',
                    color: Colors.white60, fontSize: r(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Top Bar ──────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final ArStudioController controller;
  final double Function(double) r;
  const _TopBar({required this.controller, required this.r});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r(16), vertical: r(10)),
      child: Row(
        children: [
          _GlassButton(
            icon: Icons.chevron_left_rounded,
            onTap: () => Get.back(),
            r: r,
          ),
          const Spacer(),
          ClipRRect(
            borderRadius: BorderRadius.circular(r(12)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: EdgeInsets.symmetric(
                    horizontal: r(16), vertical: r(8)),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(r(12)),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.15),
                    width: 1,
                  ),
                ),
                child: Text(
                  'AR Studio',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: r(15),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          _GlassButton(
            icon: Icons.flip_camera_ios_outlined,
            onTap: controller.flipCamera,
            r: r,
          ),
        ],
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double Function(double) r;
  const _GlassButton({
    required this.icon,
    required this.onTap,
    required this.r,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r(22)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            width: r(44),
            height: r(44),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.14),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: Icon(icon, color: Colors.white, size: r(22)),
          ),
        ),
      ),
    );
  }
}

// ─── Bottom Panel ─────────────────────────────────────────────────────────────

class _BottomPanel extends StatelessWidget {
  final ArStudioController controller;
  final double Function(double) r;
  const _BottomPanel({required this.controller, required this.r});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.vertical(top: Radius.circular(r(30))),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.52),
            borderRadius:
            BorderRadius.vertical(top: Radius.circular(r(30))),
            border: Border(
              top: BorderSide(
                  color: Colors.white.withOpacity(0.07), width: 1),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // drag handle
              SizedBox(height: r(12)),
              Container(
                width: r(36),
                height: r(4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(r(2)),
                ),
              ),
              SizedBox(height: r(20)),

              _CaptureRow(controller: controller, r: r),
              SizedBox(height: r(20)),
              _CategoryTabs(controller: controller, r: r),
              SizedBox(height: r(14)),
              _EffectsList(controller: controller, r: r),
              SizedBox(height: r(30)),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Capture Row ──────────────────────────────────────────────────────────────

class _CaptureRow extends StatelessWidget {
  final ArStudioController controller;
  final double Function(double) r;
  const _CaptureRow({required this.controller, required this.r});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _RoundIconBtn(
            icon: Icons.auto_awesome_rounded, onTap: () {}, r: r),
        SizedBox(width: r(36)),

        // Shutter button
        Obx(() => GestureDetector(
          onTap: controller.onCapture,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: r(74),
            height: r(74),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: controller.isCapturing.value
                  ? Colors.white70
                  : Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.white.withOpacity(0.3),
                  blurRadius: r(20),
                  spreadRadius: r(2),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.all(r(5)),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.black.withOpacity(0.1),
                    width: r(3),
                  ),
                ),
              ),
            ),
          ),
        )),

        SizedBox(width: r(36)),
        _RoundIconBtn(
            icon: Icons.photo_library_outlined, onTap: () {}, r: r),
      ],
    );
  }
}

class _RoundIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double Function(double) r;
  const _RoundIconBtn({
    required this.icon,
    required this.onTap,
    required this.r,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: r(48),
        height: r(48),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.1),
          border: Border.all(
            color: Colors.white.withOpacity(0.16),
            width: 1,
          ),
        ),
        child: Icon(icon, color: Colors.white, size: r(22)),
      ),
    );
  }
}

// ─── Category Tabs ────────────────────────────────────────────────────────────

class _CategoryTabs extends StatelessWidget {
  final ArStudioController controller;
  final double Function(double) r;
  const _CategoryTabs({required this.controller, required this.r});

  @override
  Widget build(BuildContext context) {
    return Obx(() => Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: ['Hand', 'Face'].map((cat) {
        final isSelected = controller.selectedCategory.value == cat;
        final emoji = cat == 'Hand' ? '🤚' : '😊';
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: r(5)),
          child: GestureDetector(
            onTap: () => controller.selectCategory(cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.symmetric(
                  horizontal: r(20), vertical: r(9)),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withOpacity(0.16)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(r(22)),
                border: Border.all(
                  color: isSelected
                      ? Colors.white.withOpacity(0.3)
                      : Colors.white.withOpacity(0.1),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppText(data: emoji, fontSize: r(14)),
                  SizedBox(width: r(6)),
                  AppText(
                    data: cat,
                      fontSize: r(14),
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: isSelected
                          ? Colors.white
                          : Colors.white54,
                    ),

                ],
              ),
            ),
          ),
        );
      }).toList(),
    ));
  }
}

// ─── Effects List ─────────────────────────────────────────────────────────────

class _EffectsList extends StatelessWidget {
  final ArStudioController controller;
  final double Function(double) r;
  const _EffectsList({required this.controller, required this.r});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: r(92),
      child: Obx(() {
        final effects = controller.currentEffects;
        return ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: r(16)),
          itemCount: effects.length,
          itemBuilder: (_, index) {
            final isSelected =
                controller.selectedEffectIndex.value == index;
            return Padding(
              padding: EdgeInsets.only(right: r(12)),
              child: GestureDetector(
                onTap: () => controller.selectEffect(index),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: r(60),
                      height: r(60),
                      decoration: BoxDecoration(
                        borderRadius:
                        BorderRadius.circular(r(16)),
                        color: isSelected
                            ? effects[index]
                            .color
                            .withOpacity(0.22)
                            : Colors.white.withOpacity(0.08),
                        border: Border.all(
                          color: isSelected
                              ? effects[index]
                              .color
                              .withOpacity(0.85)
                              : Colors.white.withOpacity(0.1),
                          width: isSelected ? 1.8 : 1,
                        ),
                        boxShadow: isSelected
                            ? [
                          BoxShadow(
                            color: effects[index]
                                .color
                                .withOpacity(0.4),
                            blurRadius: r(14),
                            spreadRadius: r(1),
                          ),
                        ]
                            : null,
                      ),
                      child: Center(
                        child: AppText(
                          data:effects[index].emoji,
                          fontSize: r(28),
                        ),
                      ),
                    ),
                    SizedBox(height: r(6)),
                    AppText(
                      data:effects[index].label,
                        fontSize: r(11),
                        color: isSelected
                            ? Colors.white
                            : Colors.white10,
                        fontWeight: isSelected
                            ? FontWeight.w500
                            : FontWeight.w400,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }),
    );
  }
}