import 'package:flutter/material.dart';

class SubjectTint {
  const SubjectTint({required this.bg, required this.fg});

  final Color bg;
  final Color fg;
}

abstract final class AppColors {
  // Surfaces
  static const Color page = Color(0xFFEFEADB);
  static const Color card = Color(0xFFFFFDF8);
  static const Color cardAlt = Color(0xFFF5F1E4);
  static const Color border = Color(0xFFE4DDC9);
  static const Color borderSoft = Color(0xFFE9E3D1);

  // Ink
  static const Color ink = Color(0xFF1B2118);
  static const Color inkSoft = Color(0xFF4A5244);
  static const Color muted = Color(0xFF6B7263);
  static const Color faint = Color(0xFF8A9184);

  // Brand
  static const Color forest = Color(0xFF24553A);
  static const Color onForest = Color(0xFFFFFDF8);
  static const Color forestSoft = Color(0xFFE6EFE9);

  // Second accent
  static const Color ochre = Color(0xFF8A5A14);
  static const Color ochreSoft = Color(0xFFF7EDD9);

  // Feedback
  static const Color danger = Color(0xFF9B3B2A);
  static const Color dangerSoft = Color(0xFFFBE7E3);
  static const Color success = forest;
  static const Color successSoft = forestSoft;
  static const Color warning = ochre;
  static const Color warningSoft = ochreSoft;

  static const Color transparent = Color(0x00000000);

  // Subject tints
  static const Color mathSoft = Color(0xFFE9EEF6);
  static const Color mathInk = Color(0xFF2E4C73);
  static const Color scienceSoft = Color(0xFFE6EFE9);
  static const Color scienceInk = Color(0xFF1F5F49);
  static const Color englishSoft = Color(0xFFF7EAE4);
  static const Color englishInk = Color(0xFF8C4526);
  static const Color codingSoft = Color(0xFFEEE7F3);
  static const Color codingInk = Color(0xFF4E3768);
  static const Color examSoft = Color(0xFFF7EDD9);
  static const Color examInk = Color(0xFF8A5A14);

  static const SubjectTint _neutralTint = SubjectTint(bg: cardAlt, fg: inkSoft);

  static SubjectTint subjectTint(String subject) {
    final String value = subject.toLowerCase();
    if (value.contains('math')) {
      return const SubjectTint(bg: mathSoft, fg: mathInk);
    }
    if (value.contains('science')) {
      return const SubjectTint(bg: scienceSoft, fg: scienceInk);
    }
    if (value.contains('english')) {
      return const SubjectTint(bg: englishSoft, fg: englishInk);
    }
    if (value.contains('coding') ||
        value.contains('programming') ||
        value.contains('computer')) {
      return const SubjectTint(bg: codingSoft, fg: codingInk);
    }
    if (value.contains('exam') ||
        value.contains('review') ||
        value.contains('test')) {
      return const SubjectTint(bg: examSoft, fg: examInk);
    }
    return _neutralTint;
  }
}
