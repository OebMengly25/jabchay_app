import 'package:flutter/material.dart';

import '../core/theme.dart';

/// The JabChay leaf mark: white leaf on a dark green rounded square.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(Icons.eco, color: Colors.white, size: size * 0.6),
    );
  }
}

/// Logo mark + "JabChay" wordmark.
class BrandRow extends StatelessWidget {
  const BrandRow({super.key, this.size = 32, this.color = AppColors.textPrimary});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        LogoMark(size: size),
        SizedBox(width: size * 0.28),
        Text(
          'JabChay',
          style: TextStyle(
            fontSize: size * 0.5,
            fontWeight: FontWeight.w700,
            color: color,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }
}
