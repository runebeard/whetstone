import 'package:flutter/material.dart';

class DeathSavePip extends StatelessWidget {
  final bool isFilled;

  const DeathSavePip({super.key, required this.isFilled});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.tertiary;
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isFilled ? accent : Colors.transparent,
        border: Border.all(color: accent, width: 2),
      ),
    );
  }
}
