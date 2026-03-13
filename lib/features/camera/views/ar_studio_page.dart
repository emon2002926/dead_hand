import 'package:dead_hand/core/widgets/text/app_text.dart';
import 'package:dead_hand/features/camera/controllers/ar_studio_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:ui';
import 'package:camera/camera.dart';
import '../services/ar_fire_overlay.dart';
import '../widgets/ar_skull_overlay.dart';
import '../widgets/ar_studio_bottom_panel.dart';
import '../widgets/ar_studio_top_bar.dart';
import '../widgets/face_box_painter.dart';



class ArStudioPage extends StatelessWidget {
  ArStudioPage({super.key});

  final ArStudioController controller = Get.put(ArStudioController());

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    double r(double v) => sw * (v / 375);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── 1. Camera preview ────────────────────────────────────────────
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

          // ── 2. Fire overlay (Face mode, closest face only) ───────────────
          // Wrapped in RepaintBoundary so the 60 fps ticker doesn't
          // invalidate the camera preview or UI layers.
          Obx(() {
            final isReady = controller.isCameraReady.value &&
                controller.cameraController != null;
            if (!isReady) return const SizedBox.shrink();
            if (controller.selectedCategory.value != 'Face') {
              return const SizedBox.shrink();
            }
            final face = controller.closestFace.value;
            if (face == null) return const SizedBox.shrink();

            return RepaintBoundary(
              child: ArFireOverlay(
                // Pass a single-element list so ArFireOverlay keeps its API,
                // but the closest-face selection already happened in the controller.
                faces: [face],
                imageSize: Size(
                  controller.cameraController!.value.previewSize!.height,
                  controller.cameraController!.value.previewSize!.width,
                ),
                isFrontCamera: controller.isFrontCamera.value,
                screenSize: Size(sw, sh),
              ),
            );
          }),

          // ── 3. Face bounding box debug guide ─────────────────────────────
          Obx(() {
            final isReady = controller.isCameraReady.value &&
                controller.cameraController != null;
            if (!isReady) return const SizedBox.shrink();
            if (controller.selectedCategory.value != 'Face') {
              return const SizedBox.shrink();
            }
            final face = controller.closestFace.value;
            if (face == null) return const SizedBox.shrink();

            return CustomPaint(
              painter: FaceBoxPainter(
                faces: [face],
                imageSize: Size(
                  controller.cameraController!.value.previewSize!.height,
                  controller.cameraController!.value.previewSize!.width,
                ),
                isFrontCamera: controller.isFrontCamera.value,
              ),
              child: const SizedBox.expand(),
            );
          }),

          // ── 4. White flash on capture ─────────────────────────────────────
          Obx(() => IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 40),
              opacity: controller.isCapturing.value ? 1.0 : 0.0,
              child: Container(color: Colors.white),
            ),
          )),

          // ── 5. UI overlay ─────────────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                ArStudioTopBar(controller: controller, r: r),
                const Spacer(),
                ArStudioBottomPanel(controller: controller, r: r),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Camera loading / error views ─────────────────────────────────────────────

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
              width: r(28), height: r(28),
              child: const CircularProgressIndicator(
                color: Colors.white30, strokeWidth: 2,
              ),
            ),
            SizedBox(height: r(14)),
            AppText(
              data: 'Starting camera...',
              color: Colors.white30, fontSize: r(13),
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
    required this.message, required this.onRetry, required this.r,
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
              Icon(Icons.camera_alt_outlined, color: Colors.white24, size: r(48)),
              SizedBox(height: r(16)),
              AppText(
                data: message, textAlign: TextAlign.center,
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
                    data: 'Retry', color: Colors.white60, fontSize: r(14),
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
