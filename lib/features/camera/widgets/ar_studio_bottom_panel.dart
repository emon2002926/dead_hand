import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/widgets/text/app_text.dart';
import '../controllers/ar_studio_controller.dart';

class ArStudioBottomPanel extends StatelessWidget {
  final ArStudioController controller;
  final double Function(double) r;

  const ArStudioBottomPanel({
    super.key,
    required this.controller,
    required this.r,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.vertical(top: Radius.circular(r(30))),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.52),
            borderRadius: BorderRadius.vertical(top: Radius.circular(r(30))),
            border: Border(
              top: BorderSide(color: Colors.white.withOpacity(0.07), width: 1),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: r(12)),
              // Drag handle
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
        _RoundIconBtn(icon: Icons.auto_awesome_rounded, onTap: () {}, r: r),
        SizedBox(width: r(36)),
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
        _RoundIconBtn(icon: Icons.photo_library_outlined, onTap: () {}, r: r),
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
          border: Border.all(color: Colors.white.withOpacity(0.16), width: 1),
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
                    color: isSelected ? Colors.white : Colors.white54,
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
            final isSelected = controller.selectedEffectIndex.value == index;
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
                        borderRadius: BorderRadius.circular(r(16)),
                        color: isSelected
                            ? effects[index].color.withOpacity(0.22)
                            : Colors.white.withOpacity(0.08),
                        border: Border.all(
                          color: isSelected
                              ? effects[index].color.withOpacity(0.85)
                              : Colors.white.withOpacity(0.1),
                          width: isSelected ? 1.8 : 1,
                        ),
                        boxShadow: isSelected
                            ? [
                          BoxShadow(
                            color:
                            effects[index].color.withOpacity(0.4),
                            blurRadius: r(14),
                            spreadRadius: r(1),
                          ),
                        ]
                            : null,
                      ),
                      child: Center(
                        child: AppText(
                          data: effects[index].emoji,
                          fontSize: r(28),
                        ),
                      ),
                    ),
                    SizedBox(height: r(6)),
                    AppText(
                      data: effects[index].label,
                      fontSize: r(11),
                      color: isSelected ? Colors.white : Colors.white10,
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