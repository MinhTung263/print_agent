import 'package:flutter/material.dart';
import 'package:print_agent/src/presentation/kit/kit.dart';

/// Nút biểu tượng trên đầu sơ đồ: vùng chạm 44x44 (dễ bấm bằng ngón tay), nền
/// xanh nhạt để thấy rõ là nút, [busy] thì hiện vòng xoay thay biểu tượng.
class AgentMapHeaderAction extends StatelessWidget {
  const AgentMapHeaderAction({
    super.key,
    required this.icon,
    required this.onTap,
    this.busy = false,
    this.tooltip,
    this.label,
    this.active = false,
  });

  /// Cạnh vùng chạm (tối thiểu 44 theo chuẩn thao tác bằng ngón tay).
  static const double size = 44;

  final IconData icon;
  final VoidCallback? onTap;
  final bool busy;

  /// Chú thích khi rê chuột (chỉ kiểu gọn của máy tính).
  final String? tooltip;

  /// Chữ ngắn cạnh biểu tượng (kiểu gọn của máy tính): nút có chữ dễ hiểu hơn biểu tượng trơn.
  final String? label;

  /// Nút bật / tắt đang BẬT: nền xanh nhạt đậm hơn.
  final bool active;

  @override
  Widget build(BuildContext context) {
    if (PrintAgentUi.compactToolbar) return _compact();
    return BaseTap(
      onTap: busy ? null : onTap,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.primaryBlueBase.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: busy
            ? PrintAgentUi.kit.spinner(size: 20)
            : Icon(icon, size: 24, color: AppColors.primaryBlueBase),
      ),
    );
  }

  /// Kiểu thanh công cụ máy tính (macOS): nút 32, không nền, biểu tượng nhỏ màu
  /// xám; rê chuột thì sáng nền nhẹ.
  Widget _compact() {
    if (label != null) return _pill();
    final button = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: busy ? null : onTap,
        borderRadius: BorderRadius.circular(8),
        hoverColor: const Color(0x0F000000),
        splashColor: const Color(0x14000000),
        highlightColor: const Color(0x14000000),
        child: SizedBox(
          width: 32,
          height: 32,
          child: Center(
            child: busy
                ? PrintAgentUi.kit.spinner(size: 16)
                : Icon(icon, size: 20, color: AppColors.dsGray2),
          ),
        ),
      ),
    );
    final tip = tooltip;
    return tip == null ? button : Tooltip(message: tip, child: button);
  }

  /// Nút có chữ: viên thuốc nền xanh nhạt, biểu tượng + chữ ngắn (kiểu thanh công cụ macOS).
  Widget _pill() {
    final color = AppColors.primaryBlueBase;
    final pill = Material(
      color: color.withValues(alpha: active ? 0.16 : 0.08),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: busy ? null : onTap,
        borderRadius: BorderRadius.circular(10),
        hoverColor: color.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SizedBox(
            height: 34,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (busy)
                  PrintAgentUi.kit.spinner(size: 16)
                else
                  Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Text(
                  label!,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final tip = tooltip;
    return tip == null ? pill : Tooltip(message: tip, child: pill);
  }
}
