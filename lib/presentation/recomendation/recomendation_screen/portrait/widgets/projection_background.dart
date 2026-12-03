import 'package:flutter/material.dart';

/// The backdrop of «Проекция Я»: the deep dark ground with the galaxy-head
/// picture standing at the bottom, shown whole (full width, never cropped) and
/// fading into the ground so white text over it stays readable.
class ProjectionBackground extends StatelessWidget {
  static const color = Color(0xFF0B1917);
  static const asset = 'assets/images/projection_bg.jpg';

  final Widget child;
  const ProjectionBackground({Key? key, required this.child}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(asset, fit: BoxFit.contain),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        // solid at the top edge (no seam), then a very light veil
                        colors: [color, Color(0x1A0B1917), Color(0x260B1917)],
                        stops: [0.0, 0.3, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}
