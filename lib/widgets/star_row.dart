import 'package:flutter/material.dart';

import '../app_theme.dart';

class StarRow extends StatelessWidget {
  final int rating;
  final double size;
  final Color? color;

  const StarRow({
    super.key,
    required this.rating,
    this.size = 16,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final Color c = color ?? AppTheme.star;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(5, (int i) {
        return Icon(
          i < rating ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: c,
        );
      }),
    );
  }
}
