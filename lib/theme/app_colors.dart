import 'package:flutter/material.dart';

/// Central color palette for TrackMe — warm "cream paper" theme.
///
/// Cream surfaces, warm orange accents, amber highlights and soft sage for
/// completed states, matching the warm design set in docs/warm-design/.
/// The legacy symbol names (purple*) are kept so every existing screen keeps
/// compiling; they now hold the warm accent ramp instead of the old blue one.
class AppColors {
  AppColors._();

  // Backgrounds
  static const Color background = Color(0xFFFAF4E4); // cream paper
  static const Color backgroundElevated = Color(0xFFFFF9EC);

  // Surfaces (non-gradient cards / inputs)
  static const Color surface = Color(0xFFFFFDF7); // warm white card
  static const Color surfaceLight = Color(0xFFF6EDDC); // inset / input fill
  static const Color surfaceBorder = Color(0xFFE8DCC6); // hairline on cream

  // Warm accent ramp (light -> deep). Formerly the blue ramp.
  static const Color purpleLight = Color(0xFFFFB27A);
  static const Color purpleMid = Color(0xFFE8552B); // primary warm orange
  static const Color purple = Color(0xFFD9481F);
  static const Color purpleDeep = Color(0xFFB33A15);
  static const Color purpleDarker = Color(0xFF8A2C10);

  // Flame / streak accent
  static const Color flameYellow = Color(0xFFF2C14E);
  static const Color flameOrange = Color(0xFFE8552B);
  static const Color flameRed = Color(0xFFC8442A);

  // Sloth mascot palette
  static const Color slothFur = Color(0xFFC9A27A);
  static const Color slothFurDark = Color(0xFF9C7752);
  static const Color slothFace = Color(0xFFF1DEC2);
  static const Color slothEyePatch = Color(0xFF6B4A32);

  // Text — warm ink on cream
  static const Color textPrimary = Color(0xFF2E2A22);
  static const Color textSecondary = Color(0xFF6B6355);
  static const Color textMuted = Color(0xFF9A9081);

  // Status
  static const Color success = Color(0xFF6E9B6A); // sage green
  static const Color danger = Color(0xFFC0503C);

  /// Warm orange gradient used for the streak card, the main CTA button and
  /// the home-screen Android widgets.
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [purpleLight, purpleMid, purpleDeep],
    stops: [0.0, 0.55, 1.0],
  );

  /// Soft cream-to-amber wash used behind the celebration overlay.
  static const LinearGradient celebrationGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFF3D6), Color(0xFFFAF4E4)],
  );

  /// Warm flame gradient for streak flame icons.
  static const LinearGradient flameGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [flameYellow, flameOrange],
  );

  /// Soft amber glow placed behind the sloth mascot on cream.
  static RadialGradient mascotGlow({double opacity = 0.35}) => RadialGradient(
        colors: [
          flameYellow.withOpacity(opacity),
          flameYellow.withOpacity(0.0),
        ],
      );
}
