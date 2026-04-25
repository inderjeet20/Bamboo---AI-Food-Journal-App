import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intake_food_journal/app_theme.dart';

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.opacity = 0.76,
    this.enableBlur = false,
    this.blurSigma = 14,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadiusGeometry borderRadius;
  final double opacity;
  final bool enableBlur;
  final double blurSigma;

  @override
  Widget build(BuildContext context) {
    final isDark = AppPalette.isDark(context);
    final fill = isDark
        ? Colors.black.withValues(alpha: 0.82)
        : Colors.white.withValues(alpha: opacity);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.13)
        : Colors.white.withValues(alpha: 0.9);

    final decoratedChild = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.26 : 0.06),
            blurRadius: isDark ? 22 : 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );

    if (!enableBlur) {
      return Container(
        margin: margin,
        child: ClipRRect(borderRadius: borderRadius, child: decoratedChild),
      );
    }

    return Container(
      margin: margin,
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: decoratedChild,
        ),
      ),
    );
  }
}

class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    required this.icon,
    required this.onTap,
    super.key,
    this.size = 38,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: EdgeInsets.zero,
      borderRadius: BorderRadius.circular(999),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: 18, color: AppPalette.inkFor(context)),
          ),
        ),
      ),
    );
  }
}
