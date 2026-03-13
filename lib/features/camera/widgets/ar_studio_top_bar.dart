import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/ar_studio_controller.dart';

class ArStudioTopBar extends StatelessWidget {
  final ArStudioController controller;
  final double Function(double) r;

  const ArStudioTopBar({
    super.key,
    required this.controller,
    required this.r,
  });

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
                padding: EdgeInsets.symmetric(horizontal: r(16), vertical: r(8)),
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