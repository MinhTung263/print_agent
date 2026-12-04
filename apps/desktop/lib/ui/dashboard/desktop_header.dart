import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:print_agent/print_agent.dart';
import 'package:window_manager/window_manager.dart';

import '../glass/glass_surface.dart';
import '../glass/glass_tokens.dart';
import '../widgets/agent_spinner.dart';

import '../../agent/desktop_agent.dart';
import '../agent_theme.dart';

/// Bộ giao diện của app máy tính: như [MaterialAgentUiKit], riêng đầu trang
/// là [DesktopHeader] (logo, cửa hàng, trạng thái, đăng xuất).
class DesktopAgentUiKit extends MaterialAgentUiKit {
  const DesktopAgentUiKit(this.agent);

  final DesktopAgent agent;

  /// Vòng chờ kiểu Cupertino cho mọi bảng của module Agent chạy trên máy tính.
  @override
  Widget spinner({double size = 18, Color? color}) =>
      AgentSpinner(size: size, color: color);

  /// Trang trên nền kính: nền loang màu, đầu trang trong suốt.
  @override
  Widget page({required String title, required Widget body}) => GlassBackdrop(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: DesktopHeader(agent: agent),
      body: body,
    ),
  );

  @override
  Widget card({required Widget child}) =>
      GlassCard(padding: const EdgeInsets.all(16), child: child);

  @override
  Widget divider() => const GlassDivider();

  /// Nút kiểu macOS: chữ nhật bo 10, cao 40. Nút nguy hiểm (nền đỏ, VD "Xoá máy in")
  /// dùng nền đỏ nhạt + chữ đỏ thay vì khối đỏ đặc.
  @override
  Widget button({
    required String title,
    required VoidCallback? onPressed,
    Color? backgroundColor,
    Color? titleColor,
  }) {
    final bg = backgroundColor ?? AgentColors.primary;
    final destructive =
        backgroundColor != null &&
        backgroundColor.r > 0.7 &&
        backgroundColor.g < 0.35 &&
        backgroundColor.b < 0.35;
    return SizedBox(
      height: 40,
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: destructive ? bg.withValues(alpha: 0.12) : bg,
          foregroundColor: destructive ? bg : (titleColor ?? Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(
          title.tr,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  /// Ô nhập bo 12, nền trắng, vòng nhấn xanh khi chọn.
  @override
  Widget input({
    required TextEditingController controller,
    required String label,
    bool obscureText = false,
  }) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 6),
        child: Text(
          label.tr,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AgentColors.textSecondary,
          ),
        ),
      ),
      TextField(
        controller: controller,
        obscureText: obscureText,
        decoration: const InputDecoration(),
      ),
    ],
  );

  @override
  Widget selectableCard({
    required bool isSelected,
    required VoidCallback? onTap,
    EdgeInsetsGeometry? padding,
    required Widget child,
  }) => tap(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: padding ?? const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFE6F1F8) : Colors.white,
        borderRadius: BorderRadius.circular(GlassRadius.control + 4),
        border: Border.all(
          color: isSelected ? AgentColors.primary : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: child,
    ),
  );

  /// Bảng nổi bằng kính, bo 28.
  @override
  Future<T?> showSheet<T>({required Widget body, String? headerTitle}) =>
      Get.dialog<T>(
        Dialog(
          elevation: 0,
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480, maxHeight: 680),
            child: GlassSurface(
              radius: GlassRadius.sheet,
              blur: GlassBlur.bar,
              fill: GlassColors.glassFillStrong,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (headerTitle != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 12, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              headerTitle.tr,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AgentColors.text,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: Get.back<void>,
                            icon: const Icon(Icons.close_rounded),
                            style: IconButton.styleFrom(
                              backgroundColor: GlassColors.hairline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Flexible(child: SingleChildScrollView(child: body)),
                ],
              ),
            ),
          ),
        ),
      );
}

/// Đầu trang nổi bằng kính: logo + "Trạm in" + cửa hàng | trạng thái | menu tài
/// khoản (đăng xuất).
class DesktopHeader extends StatelessWidget implements PreferredSizeWidget {
  const DesktopHeader({super.key, required this.agent});

  final DesktopAgent agent;

  static const double height = 56;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: agent,
    builder: (context, _) {
      final c = agent.config;
      final store = c.companyName;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        // Kéo thanh này để di chuyển cửa sổ (macOS không còn thanh tiêu đề).
        child: DragToMoveArea(
          child: SizedBox(
            height: height,
            child: Row(
              children: [
                // macOS: chừa chỗ cho 3 nút đóng / thu / phóng.
                if (Platform.isMacOS) const SizedBox(width: 68),
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: Image.asset(
                    'assets/app/app_icon.png',
                    width: 30,
                    height: 30,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Trạm in',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AgentColors.text,
                  ),
                ),
                if (store.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      store,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AgentColors.textSecondary,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                _StatusPill(on: agent.isOn),
                const SizedBox(width: 10),
                _AccountMenu(agent: agent),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu({required this.agent});

  final DesktopAgent agent;

  @override
  Widget build(BuildContext context) {
    final c = agent.config;
    final initial = (c.companyName.isNotEmpty ? c.companyName : 'T')
        .characters
        .first
        .toUpperCase();
    return PopupMenuButton<String>(
      tooltip: 'Tài khoản',
      offset: const Offset(0, 48),
      color: Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(GlassRadius.control + 2),
      ),
      onSelected: (v) {
        if (v == 'logout') unawaited(agent.logout());
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          height: 52,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                c.companyName,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AgentColors.text,
                ),
              ),
              Text(
                c.userName,
                style: const TextStyle(
                  fontSize: 13,
                  color: AgentColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        // Đường kẻ mảnh, thụt hai bên (PopupMenuDivider mặc định dày và sát mép).
        const PopupMenuItem<String>(
          enabled: false,
          height: 1,
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: GlassDivider(),
        ),
        const PopupMenuItem<String>(
          value: 'logout',
          height: 40,
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 18, color: AgentColors.error),
              SizedBox(width: 10),
              Text(
                'Đăng xuất',
                style: TextStyle(fontSize: 14, color: AgentColors.error),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AgentColors.primary,
          shape: BoxShape.circle,
        ),
        child: Text(
          initial,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final color = on ? AgentColors.success : AgentColors.muted;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(GlassRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: color),
          const SizedBox(width: 6),
          Text(
            on ? 'Đang hoạt động' : 'Đang tắt',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: on ? AgentColors.success : AgentColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
