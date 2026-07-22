import 'package:flutter/material.dart';

/// A circular avatar with a deterministic gradient derived from [name] —
/// gives every user/profile a distinct, consistent color without storing
/// one, and reads much richer than a flat `CircleAvatar`.
class GradientAvatar extends StatelessWidget {
  const GradientAvatar({
    required this.name,
    this.radius = 24,
    this.icon,
    super.key,
  });

  final String name;
  final double radius;

  /// When set, shows this icon instead of the name's initial (used for
  /// voice profiles, which represent a voice rather than a person).
  final IconData? icon;

  /// A small fixed palette of hue pairs so every gradient still feels like
  /// part of the same brand, rather than fully random colors.
  static const _palette = [
    [Color(0xFF7C6AF0), Color(0xFF5B4FE9)],
    [Color(0xFF4FA8E9), Color(0xFF3C7EEA)],
    [Color(0xFFE96A9B), Color(0xFFEA5C7A)],
    [Color(0xFF4FE0C0), Color(0xFF2FBFA0)],
    [Color(0xFFF0A24F), Color(0xFFEA7C3C)],
    [Color(0xFF9B6AE9), Color(0xFF7A4FE0)],
  ];

  List<Color> get _colors {
    final hash = name.isEmpty ? 0 : name.codeUnits.fold<int>(0, (a, b) => a + b);
    return _palette[hash % _palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name.trim()[0].toUpperCase() : '?';
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: _colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, color: Colors.white, size: radius * 0.9)
          : Text(
              initial,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: radius * 0.8,
              ),
            ),
    );
  }
}
