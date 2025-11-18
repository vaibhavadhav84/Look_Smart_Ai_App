import 'package:flutter/material.dart';

class GradientTextWidget extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Gradient gradient;

  const GradientTextWidget({
    super.key,
    required this.text,
    required this.gradient,
    this.style = const TextStyle(),
  });

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      // The shader you want to apply
      shaderCallback: (bounds) {
        return gradient.createShader(
          Rect.fromLTWH(0, 0, bounds.width, bounds.height),
        );
      },
      // Blend mode for the shader (SourceIn is common for text)
      blendMode: BlendMode.srcIn,
      // The child widget (your Text)
      child: Text(text, style: style),
    );
  }
}
