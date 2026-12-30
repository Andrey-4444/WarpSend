import 'dart:ui';
import 'package:flutter/material.dart';

class GlassContainer extends StatelessWidget {
  /// The widget to display inside the glass effect.
  final Widget child;

  /// Optional border radius – defaults to 12 logical pixels.
  final BorderRadiusGeometry borderRadius;

  /// Optional padding around the child – defaults to 12 on all sides.
  final EdgeInsetsGeometry padding;

  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.padding = const EdgeInsets.all(12),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      
      child: BackdropFilter(
        // The sigma values control the blur intensity.
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: padding,
          // Semi‑transparent white with a subtle gradient.
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.white.withOpacity(0.15),
                Colors.white.withOpacity(0.05),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            // A thin white border adds the glass‑look.
            border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
            borderRadius: borderRadius,
          ),
          child: child,
        ),
      ),
    );
  }
}
