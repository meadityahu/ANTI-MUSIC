// ANTI MUSIC — Cross-platform Navidrome/OpenSubsonic music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'package:material_ui/material_ui.dart';

class ArtworkTile extends StatelessWidget {
  final String? imageUrl;
  final List<Color> palette;
  final double size;
  final double borderRadius;
  final String? label;
  final List<BoxShadow>? shadows;

  const ArtworkTile({
    super.key,
    this.imageUrl,
    required this.palette,
    required this.size,
    this.borderRadius = 12,
    this.label,
    this.shadows,
  });

  @override
  Widget build(BuildContext context) {
    final c0 = palette.isNotEmpty ? palette[0] : const Color(0xFFFA2D48);
    final c1 = palette.length > 1 ? palette[1] : const Color(0xFF4C1D95);
    final c2 = palette.length > 2 ? palette[2] : const Color(0xFF0F172A);

    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c0, c1, c2],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -size * 0.22,
            top: -size * 0.22,
            child: Container(
              width: size * 0.85,
              height: size * 0.85,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.14),
              ),
            ),
          ),
          Positioned(
            left: -size * 0.18,
            bottom: -size * 0.2,
            child: Container(
              width: size * 0.72,
              height: size * 0.72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.22),
              ),
            ),
          ),
          Center(
            child: Icon(
              Icons.graphic_eq_rounded,
              color: Colors.white.withValues(alpha: 0.85),
              size: (size * 0.34).clamp(16.0, 72.0),
            ),
          ),
          if (label != null && size >= 120)
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Text(
                label!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: (size * 0.065).clamp(10.0, 14.0),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                ),
              ),
            ),
        ],
      ),
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: shadows,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: (imageUrl != null && imageUrl!.isNotEmpty)
            ? Image.network(
                imageUrl!,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : fallback,
              )
            : fallback,
      ),
    );
  }
}
