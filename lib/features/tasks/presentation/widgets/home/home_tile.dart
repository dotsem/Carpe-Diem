import 'package:carpe_diem/core/constants/app_motion.dart';
import 'package:flutter/material.dart';

/// Rounded 52×60 tile shared by the home day strip and the deadlines shortcut.
class HomeTile extends StatelessWidget {
  final Color color;
  final VoidCallback onTap;
  final Widget child;

  const HomeTile({
    required this.color,
    required this.onTap,
    required this.child,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return AnimatedContainer(
      duration: AppDurations.normal,
      curve: AppCurves.standard,
      width: 52,
      height: 60,
      decoration: BoxDecoration(color: color, borderRadius: radius),
      // why: the ripple needs a Material above the animated decoration.
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          mouseCursor: SystemMouseCursors.click,
          borderRadius: radius,
          child: Center(child: child),
        ),
      ),
    );
  }
}
