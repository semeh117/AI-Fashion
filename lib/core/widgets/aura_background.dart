import 'package:flutter/material.dart';

class AuraBackground extends StatelessWidget {
  const AuraBackground({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.enableScroll = false,
  });

  final Widget child;
  final EdgeInsets padding;
  final bool enableScroll;

  @override
  Widget build(BuildContext context) {
    final body = Padding(
      padding: padding,
      child: child,
    );

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF3F7F8),
            Color(0xFFE8EFF2),
            Color(0xFFF4F2ED),
          ],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            top: -120,
            left: -80,
            child: _AuraBlob(
              size: 280,
              colors: [Color(0x3327847C), Color(0x001F6F65)],
            ),
          ),
          const Positioned(
            bottom: -160,
            right: -90,
            child: _AuraBlob(
              size: 340,
              colors: [Color(0x33CFAF77), Color(0x00B88A45)],
            ),
          ),
          Positioned.fill(
            child: enableScroll
                ? SingleChildScrollView(child: body)
                : body,
          ),
        ],
      ),
    );
  }
}

class _AuraBlob extends StatelessWidget {
  const _AuraBlob({
    required this.size,
    required this.colors,
  });

  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: colors),
        ),
      ),
    );
  }
}
