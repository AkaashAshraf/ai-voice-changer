import 'package:flutter/material.dart';

/// Small animated equalizer-style bars, shown next to a play button while
/// audio is actively playing. Purely decorative (no real audio levels),
/// but reads as "this is playing right now" far better than a static icon.
class SoundWaveBars extends StatefulWidget {
  const SoundWaveBars({
    this.isActive = true,
    this.color,
    this.barCount = 4,
    this.height = 18,
    super.key,
  });

  final bool isActive;
  final Color? color;
  final int barCount;
  final double height;

  @override
  State<SoundWaveBars> createState() => _SoundWaveBarsState();
}

class _SoundWaveBarsState extends State<SoundWaveBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.isActive) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant SoundWaveBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.isActive) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(widget.barCount, (i) {
              // Offset each bar's phase so they don't all move in lockstep.
              final phase = (_controller.value + i * 0.27) % 1.0;
              final t = widget.isActive
                  ? (0.35 + 0.65 * (1 - (phase - 0.5).abs() * 2))
                  : 0.25;
              return Container(
                width: 3,
                height: widget.height * t,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
