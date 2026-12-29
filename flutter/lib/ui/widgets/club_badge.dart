import 'package:flutter/material.dart';

import '../../core/club_logos.dart';

/// A club's badge, falling back to its initials if the asset is missing.
class ClubBadge extends StatelessWidget {
  const ClubBadge({super.key, required this.logo, this.name, this.size = 28});

  final String logo;
  final String? name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      clubLogoAsset(logo),
      fit: BoxFit.contain,
      errorBuilder: (context, _, _) => _Initials(name ?? logo, size),
    );
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox.square(
      dimension: size,
      // Some badges are dark (e.g. Juventus), so sit them on a light disc in
      // dark mode to keep them visible.
      child: dark
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: EdgeInsets.all(size * 0.12),
                child: image,
              ),
            )
          : image,
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials(this.text, this.size);

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final words = text.split(RegExp(r'[\s_]+')).where((w) => w.isNotEmpty);
    final initials = words.take(2).map((w) => w[0].toUpperCase()).join();
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: scheme.secondaryContainer,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: size * 0.38,
          fontWeight: FontWeight.w700,
          color: scheme.onSecondaryContainer,
        ),
      ),
    );
  }
}
