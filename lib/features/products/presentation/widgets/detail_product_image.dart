import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../l10n/app_localizations.dart';

class DetailProductImage extends StatelessWidget {
  final String? imageUrl;
  final BoxFit fit;

  const DetailProductImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim() ?? '';
    final l10n = AppLocalizations.of(context)!;

    if (url.isEmpty) {
      return _ImagePlaceholder(
        icon: Icons.inventory_2_outlined,
        label: l10n.noImageAvailable,
      );
    }

    return Image.network(
      url,
      width: double.infinity,
      height: double.infinity,
      fit: fit,
      alignment: Alignment.center,
      errorBuilder: (context, error, stackTrace) => _ImagePlaceholder(
        icon: Icons.broken_image_outlined,
        label: l10n.imageUnavailable,
      ),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;

        return Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              value: progress.expectedTotalBytes == null
                  ? null
                  : progress.cumulativeBytesLoaded /
                        progress.expectedTotalBytes!,
            ),
          ),
        );
      },
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ImagePlaceholder({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Fits any box: in a small thumbnail only an icon sized to the box,
    // in the large image the icon and the label (no "OVERFLOWED" stripes).
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        final small = side.isFinite && side < 140;
        final iconSize = small ? (side * 0.45).clamp(12.0, 58.0) : 58.0;
        final iconWidget = Icon(
          icon,
          size: iconSize,
          color: colorScheme.onSurfaceVariant,
        );
        if (small) return Center(child: iconWidget);
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconWidget,
                const SizedBox(height: 8),
                Text(
                  label,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
