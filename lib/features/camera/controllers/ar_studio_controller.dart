import 'package:camera/camera.dart';
import 'package:dead_hand/core/widgets/snakbar/custom_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:get/get.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_selfie_segmentation/google_mlkit_selfie_segmentation.dart';
import '../models/ar_studio_model.dart';



class ArStudioController extends GetxController {
  CameraController? cameraController;

  // ── State ──────────────────────────────────────────────────────────────────
  final selectedCategory  = 'Hand'.obs;
  final selectedEffectIndex = (-1).obs;
  final isCapturing       = false.obs;
  final isCameraReady     = false.obs;
  final isFrontCamera     = false.obs;
  final cameraError       = ''.obs;

  // ── Detection results ──────────────────────────────────────────────────────
  // Only ever holds the single closest face — null when none detected.
  final closestFace       = Rxn<Face>();
  final detectedPoses     = <Pose>[].obs;
  final segmentationMask  = Rxn<SegmentationMask>();

  bool _isDetecting = false;

  // Frame-skip counter: process 1 in every N camera frames.
  // ML Kit runs ~15–20 fps on mid-range phones; camera fires at 30 fps.
  // Skipping every other frame halves CPU load with zero visible difference.
  static const int _frameSkip = 2;
  int _frameCount = 0;

  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true,
      enableClassification: false,
      enableTracking: true,
      performanceMode: FaceDetectorMode.fast,
    ),
  );

  final PoseDetector _poseDetector = PoseDetector(
    options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
  );

  final SelfieSegmenter _segmenter = SelfieSegmenter(
    mode: SegmenterMode.stream,
    enableRawSizeMask: false,
  );

  final Map<String, List<ArEffect>> effects = {
    'Hand': [
      ArEffect(label: 'Fire',      emoji: '🔥', color: const Color(0xFFFF4500)),
      ArEffect(label: 'Ice',       emoji: '❄️', color: const Color(0xFF00BFFF)),
      ArEffect(label: 'Lightning', emoji: '⚡', color: const Color(0xFFFFD700)),
      ArEffect(label: 'Glow',      emoji: '✨', color: const Color(0xFFDA70D6)),
      ArEffect(label: 'Smoke',     emoji: '💨', color: const Color(0xFF808080)),
      ArEffect(label: 'Spark',     emoji: '🌟', color: const Color(0xFFFFA500)),
    ],
    'Face': [
      ArEffect(label: 'Blush',  emoji: '😊', color: const Color(0xFFFF69B4)),
      ArEffect(label: 'Crown',  emoji: '👑', color: const Color(0xFFFFD700)),
      ArEffect(label: 'Neon',   emoji: '🌈', color: const Color(0xFF39FF14)),
      ArEffect(label: 'Mask',   emoji: '🎭', color: const Color(0xFF9B59B6)),
      ArEffect(label: 'Stars',  emoji: '⭐', color: const Color(0xFFFFEC00)),
      ArEffect(label: 'Aura',   emoji: '🔮', color: const Color(0xFF7B68EE)),
    ],
  };

  @override
  void onInit() {
    super.onInit();
    initCamera();
  }

  @override
  void onClose() async {
    await cameraController?.stopImageStream();
    await cameraController?.dispose();
    _faceDetector.close();
    _poseDetector.close();
    _segmenter.close();
    super.onClose();
  }

  // ── Camera ─────────────────────────────────────────────────────────────────
  Future<void> initCamera() async {
    try {
      isCameraReady.value = false;
      cameraError.value   = '';

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        cameraError.value = 'No cameras found on device';
        return;
      }

      final selectedCam = isFrontCamera.value
          ? cameras.firstWhere(
              (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first)
          : cameras.firstWhere(
              (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first);

      final controller = CameraController(
        selectedCam,
        ResolutionPreset.medium, // medium = ~720p; keeps frame buffers small
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await controller.initialize();
      await cameraController?.dispose();
      cameraController = controller;
      isCameraReady.value = true;
      cameraController!.startImageStream(_processFrame);
    } on CameraException catch (e) {
      cameraError.value = e.description ?? 'Camera error';
    } catch (e) {
      cameraError.value = 'Unexpected error: $e';
    }
  }

  Future<void> flipCamera() async {
    isFrontCamera.value = !isFrontCamera.value;
    await initCamera();
  }

  // ── Capture ────────────────────────────────────────────────────────────────
  Future<void> onCapture() async {
    if (!isCameraReady.value || cameraController == null) return;
    isCapturing.value = true;
    try {
      await cameraController!.stopImageStream();
      final file = await cameraController!.takePicture();
      await Gal.putImage(file.path);
      CustomSnackBar.success('Photo saved to gallery');
    } on GalException {
      CustomSnackBar.error('Could not save photo');
    } on CameraException catch (e) {
      debugPrint('Capture error: ${e.description}');
    } finally {
      await Future.delayed(const Duration(milliseconds: 200));
      isCapturing.value = false;
      await cameraController!.startImageStream(_processFrame);
    }
  }

  // ── Selection ──────────────────────────────────────────────────────────────
  void selectCategory(String category) {
    selectedCategory.value      = category;
    selectedEffectIndex.value   = -1;
    closestFace.value           = null;
    detectedPoses.value         = [];
  }

  void selectEffect(int index) {
    selectedEffectIndex.value =
    selectedEffectIndex.value == index ? -1 : index;
  }

  List<ArEffect> get currentEffects => effects[selectedCategory.value] ?? [];

  // ── Frame processing ───────────────────────────────────────────────────────
  Future<void> _processFrame(CameraImage image) async {
    // Frame skip — drop every other frame to halve CPU/GPU load
    _frameCount++;
    if (_frameCount % _frameSkip != 0) return;

    // Guard: skip if previous detection hasn't finished yet
    if (_isDetecting) return;
    _isDetecting = true;

    try {
      final inputImage = _buildInputImage(image);

      if (selectedCategory.value == 'Face') {
        // Run face detection and segmentation in parallel
        final results = await Future.wait([
          _faceDetector.processImage(inputImage),
          _segmenter.processImage(inputImage),
        ]);

        final faces = results[0] as List<Face>;
        segmentationMask.value = results[1] as SegmentationMask?;

        // Pick the closest face (largest bounding box = nearest to camera)
        closestFace.value = faces.isEmpty
            ? null
            : faces.reduce((a, b) =>
        a.boundingBox.width * a.boundingBox.height >
            b.boundingBox.width * b.boundingBox.height
            ? a
            : b);
      } else {
        // Hand / pose mode — no face detection needed
        closestFace.value = null;
        detectedPoses.value = await _poseDetector.processImage(inputImage);
      }
    } catch (e) {
      debugPrint('Detection error: $e');
    } finally {
      _isDetecting = false;
    }
  }

  // ── InputImage builder ─────────────────────────────────────────────────────
  InputImage _buildInputImage(CameraImage image) {
    final rotation = InputImageRotationValue.fromRawValue(
      cameraController!.description.sensorOrientation,
    ) ??
        InputImageRotation.rotation0deg;

    final int width  = image.width;
    final int height = image.height;
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final nv21 = Uint8List(width * height + width * height ~/ 2);

    // Y plane — strip row padding
    for (int i = 0; i < height; i++) {
      nv21.setRange(
        i * width,
        i * width + width,
        yPlane.bytes,
        i * yPlane.bytesPerRow,
      );
    }

    // Interleave V/U → NV21
    int uvIndex = width * height;
    for (int row = 0; row < height ~/ 2; row++) {
      for (int col = 0; col < width ~/ 2; col++) {
        nv21[uvIndex++] =
        vPlane.bytes[row * vPlane.bytesPerRow + col * vPlane.bytesPerPixel!];
        nv21[uvIndex++] =
        uPlane.bytes[row * uPlane.bytesPerRow + col * uPlane.bytesPerPixel!];
      }
    }

    return InputImage.fromBytes(
      bytes: nv21,
      metadata: InputImageMetadata(
        size:         Size(width.toDouble(), height.toDouble()),
        rotation:     rotation,
        format:       InputImageFormat.nv21,
        bytesPerRow:  width,
      ),
    );
  }
}