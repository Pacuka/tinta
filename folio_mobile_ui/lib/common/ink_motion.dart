import 'package:flutter/material.dart';

const _blobAsset = 'assets/icons/ic_splash.png';

/// Small ink blot that "breathes" while data is refreshing.
class InkPulse extends StatefulWidget {
  const InkPulse({super.key, this.size = 34});

  final double size;

  @override
  State<InkPulse> createState() => _InkPulseState();
}

class _InkPulseState extends State<InkPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = CurvedAnimation(parent: _c, curve: Curves.easeInOut);
    return AnimatedBuilder(
      animation: t,
      builder: (context, _) => Opacity(
        opacity: 0.55 + 0.45 * t.value,
        child: Transform.scale(
          scale: 0.85 + 0.2 * t.value,
          child: Image.asset(_blobAsset,
              width: widget.size,
              height: widget.size,
              color: Theme.of(context).colorScheme.secondary,
              colorBlendMode: BlendMode.srcIn),
        ),
      ),
    );
  }
}
