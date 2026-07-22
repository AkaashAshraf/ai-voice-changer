import 'package:flutter/material.dart';

/// Big circular record button. Idle: a still gradient circle with a mic
/// icon. Recording: the same circle in red, plus two soft rings that
/// continuously expand and fade — a lightweight "listening" animation
/// that doesn't need any audio-level metering to look alive.
class PulsingMicButton extends StatefulWidget {
  const PulsingMicButton({
    required this.isRecording,
    required this.onTap,
    this.icon = Icons.mic_rounded,
    super.key,
  });

  final bool isRecording;
  final VoidCallback onTap;
  final IconData icon;

  @override
  State<PulsingMicButton> createState() => _PulsingMicButtonState();
}

class _PulsingMicButtonState extends State<PulsingMicButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final activeColor = widget.isRecording ? scheme.error : scheme.primary;

    return SizedBox(
      width: 180,
      height: 180,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.isRecording)
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    _ring(activeColor, _controller.value),
                    _ring(activeColor, (_controller.value + 0.5) % 1.0),
                  ],
                );
              },
            ),
          Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: widget.onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 108,
                height: 108,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      activeColor,
                      Color.lerp(activeColor, Colors.black, 0.15) ??
                          activeColor,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.35),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  widget.isRecording ? Icons.stop_rounded : widget.icon,
                  color: Colors.white,
                  size: 40,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ring(Color color, double t) {
    final size = 108 + t * 72;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: color.withValues(alpha: (1 - t) * 0.5),
          width: 2,
        ),
      ),
    );
  }
}
