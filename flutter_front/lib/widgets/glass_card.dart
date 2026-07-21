import 'package:flutter/material.dart';
import 'dart:ui';
import '../config/colors.dart';

class GlassCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? borderWidth;
  final Color? borderColor;
  final BorderSide? leftBorder;
  final BorderSide? topBorder;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderWidth,
    this.borderColor,
    this.leftBorder,
    this.topBorder,
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: _isHovered
              ? KineticNoirColors.glassBackground.withOpacity(0.08)
              : KineticNoirColors.glassBackground,
          borderRadius: BorderRadius.zero,
          border: Border(
            left: widget.leftBorder ?? BorderSide.none,
            top: widget.topBorder ?? BorderSide.none,
            right: BorderSide(
              color: _isHovered
                  ? KineticNoirColors.primaryContainer.withOpacity(0.4)
                  : widget.borderColor ?? KineticNoirColors.glassBorder,
              width: widget.borderWidth ?? 1.0,
            ),
            bottom: BorderSide(
              color: _isHovered
                  ? KineticNoirColors.primaryContainer.withOpacity(0.4)
                  : widget.borderColor ?? KineticNoirColors.glassBorder,
              width: widget.borderWidth ?? 1.0,
            ),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.zero,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Padding(
              padding: widget.padding ?? const EdgeInsets.all(16.0),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
