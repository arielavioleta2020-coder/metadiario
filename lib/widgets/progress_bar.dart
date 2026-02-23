import 'package:flutter/material.dart';

class ProgressBar extends StatelessWidget {
  final double progress; // valor entre 0 y 1
  final Color color;

  const ProgressBar({Key? key, required this.progress, required this.color})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: progress.clamp(0.0, 1.0),
        backgroundColor: color.withOpacity(0.2),
        valueColor: AlwaysStoppedAnimation<Color>(color),
        minHeight: 8,
      ),
    );
  }
}