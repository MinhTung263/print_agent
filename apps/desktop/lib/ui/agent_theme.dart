import 'package:flutter/material.dart';

import 'glass/glass_surface.dart';
import 'glass/glass_tokens.dart';

/// Màu + kiểu dùng chung. Giữ xanh EasyPOS #0074BD và tím Agent; hình khối theo
/// ngôn ngữ "kính" (nút viên thuốc cao 44, ô nhập bo 12, thẻ bo 20) — xem `glass/`.
abstract final class AgentColors {
  static const primary = Color(0xFF0074BD);
  static const agent = Color(0xFF8443F7);
  static const success = Color(0xFF16A34A);
  static const warning = Color(0xFFF59E0B);
  static const error = Color(0xFFDC2626);
  static const bg = GlassColors.page;
  static const card = Colors.white;
  static const border = Color(0x14000000);
  static const text = Color(0xFF111827);
  static const textSecondary = Color(0xFF5F6B7C);
  static const muted = Color(0xFF9CA3AF);
}

ThemeData agentTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AgentColors.primary,
      primary: AgentColors.primary,
      surface: AgentColors.card,
    ),
    scaffoldBackgroundColor: AgentColors.bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AgentColors.text,
      displayColor: AgentColors.text,
    ),
    switchTheme: SwitchThemeData(
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: AgentColors.muted),
      border: _inputBorder(AgentColors.border),
      enabledBorder: _inputBorder(AgentColors.border),
      focusedBorder: _inputBorder(AgentColors.primary, 1.4),
      errorBorder: _inputBorder(AgentColors.error),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 38),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: _buttonShape,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 38),
        shape: _buttonShape,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AgentColors.bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(GlassRadius.sheet),
      ),
    ),
  );
}

/// Nút kiểu macOS: hình chữ nhật bo nhẹ (không phải viên thuốc).
final _buttonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(10),
);

OutlineInputBorder _inputBorder(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(GlassRadius.control),
      borderSide: BorderSide(color: color, width: width),
    );

/// Thẻ trắng bo 20, bóng nhẹ, không viền.
class AgentCard extends StatelessWidget {
  const AgentCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) =>
      GlassCard(padding: padding, child: child);
}

/// Tiêu đề nhỏ của một nhóm.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AgentColors.text,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
