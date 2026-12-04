import 'package:flutter/material.dart';

import '../agent_theme.dart';
import 'glass_surface.dart';

/// Nhóm hàng kiểu "Cài đặt" của Apple: một thẻ trắng chứa nhiều hàng, giữa các
/// hàng có vạch ngăn thụt vào, tiêu đề nhóm viết nhỏ phía trên.
class GlassGroup extends StatelessWidget {
  const GlassGroup({
    super.key,
    this.title,
    this.footer,
    required this.children,
  });

  final String? title;
  final String? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (title != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            title!,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AgentColors.textSecondary,
            ),
          ),
        ),
      GlassCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              // Thụt vào đúng chỗ chữ bắt đầu: sau biểu tượng 30 + khoảng cách 12.
              if (i > 0)
                GlassDivider(
                  indent:
                      children[i] is GlassRow &&
                          (children[i] as GlassRow).icon != null
                      ? 58
                      : 16,
                ),
              children[i],
            ],
          ],
        ),
      ),
      if (footer != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            footer!,
            style: const TextStyle(
              fontSize: 12,
              height: 1.35,
              color: AgentColors.textSecondary,
            ),
          ),
        ),
    ],
  );
}

/// Một hàng trong [GlassGroup]: biểu tượng, tiêu đề, giá trị phụ, phần cuối
/// (công tắc / mũi tên). Có [onTap] thì hiện mũi tên nếu không truyền [trailing].
class GlassRow extends StatelessWidget {
  const GlassRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor = AgentColors.primary,
    this.titleColor = AgentColors.text,
    this.value,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color iconColor;
  final Color titleColor;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: iconColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: titleColor,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.3,
                        color: AgentColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (value != null) ...[
            const SizedBox(width: 12),
            Text(
              value!,
              style: const TextStyle(
                fontSize: 15,
                color: AgentColors.textSecondary,
              ),
            ),
          ],
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          if (trailing == null && onTap != null) ...[
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AgentColors.muted,
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}
