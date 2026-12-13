import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';
import '../utils/avatar_colors.dart';

/// A coloured circle with the user's initial. Decorative, so it is excluded
/// from semantics; the surrounding row carries the name.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.size = 40});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AvatarColors.colorFor(name),
          shape: BoxShape.circle,
        ),
        child: Text(
          AvatarColors.initial(name),
          style: GoogleFonts.dmSans(
            fontSize: size * 0.42,
            fontWeight: FontWeight.w700,
            color: LightPalette.surface,
          ),
        ),
      ),
    );
  }
}
