import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Network image with a loading placeholder and a graceful fallback
/// (green tile + cup icon) when the URL is missing or fails to load.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.url,
    this.height,
    this.width,
    this.borderRadius,
    this.fit = BoxFit.cover,
  });

  final String url;
  final double? height;
  final double? width;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  Widget get _fallback => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFDCE9E1), Color(0xFFC7DBCF)],
          ),
        ),
        child: const Icon(
          Icons.local_drink_rounded,
          color: AppColors.primary,
          size: 30,
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return _fallback;

    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.zero,
      child: Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: AppColors.chipFill,
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => _fallback,
      ),
    );
  }
}
