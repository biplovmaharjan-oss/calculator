import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

enum CalcButtonStyle { digit, function, operator, equals }

class CalcButton extends StatefulWidget {
  const CalcButton({
    super.key,
    required this.label,
    required this.onTap,
    this.style = CalcButtonStyle.digit,
    this.icon,
    this.onLongPress,
  });

  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final CalcButtonStyle style;

  @override
  State<CalcButton> createState() => _CalcButtonState();
}

class _CalcButtonState extends State<CalcButton> {
  bool _pressed = false;

  Color get _background {
    switch (widget.style) {
      case CalcButtonStyle.digit:
        return AppTheme.surface;
      case CalcButtonStyle.function:
        return AppTheme.surfaceHigh;
      case CalcButtonStyle.operator:
        return const Color(0xFF2F2519);
      case CalcButtonStyle.equals:
        return AppTheme.accent;
    }
  }

  Color get _foreground {
    switch (widget.style) {
      case CalcButtonStyle.digit:
        return AppTheme.textPrimary;
      case CalcButtonStyle.function:
        return AppTheme.textMuted;
      case CalcButtonStyle.operator:
        return AppTheme.accent;
      case CalcButtonStyle.equals:
        return Colors.black;
    }
  }

  void _handleTap() {
    HapticFeedback.selectionClick();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: _handleTap,
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              HapticFeedback.mediumImpact();
              widget.onLongPress!();
            },
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          decoration: BoxDecoration(
            color: _pressed
                ? Color.alphaBlend(Colors.white.withValues(alpha: 0.07), _background)
                : _background,
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: widget.icon != null
              ? Icon(widget.icon, color: _foreground, size: 24)
              : Text(
                  widget.label,
                  style: TextStyle(
                    color: _foreground,
                    fontSize: widget.style == CalcButtonStyle.function ? 22 : 26,
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
        ),
      ),
    );
  }
}
