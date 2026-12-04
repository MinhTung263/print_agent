import 'package:flutter/material.dart';
import 'package:print_agent/src/presentation/kit/kit.dart';

/// Nhóm hàng kiểu "inset grouped" của macOS / iOS: nền trắng nhạt bo góc, các
/// hàng ngăn bằng đường kẻ mảnh thụt vào, không viền đậm. Dùng cho chi tiết máy
/// in trên máy tính ([PrintAgentUi.groupedDetail]).
class AgentGroup extends StatelessWidget {
  const AgentGroup({
    super.key,
    required this.children,
    this.title,
    this.footer,
  });

  final List<Widget> children;

  /// Khoá chuỗi đa ngôn ngữ của tiêu đề nhóm (chữ nhỏ phía trên).
  final String? title;

  /// Khoá chuỗi đa ngôn ngữ của chú thích dưới nhóm.
  final String? footer;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      if (title != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: AppText(
            title!,
            variant: .captionStrong,
            tone: .secondary,
            maxLines: 1,
          ),
        ),
      DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xCCFFFFFF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0x14000000), width: 0.5),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  const Divider(
                    height: 0.5,
                    thickness: 0.5,
                    indent: 16,
                    color: Color(0x24000000),
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ),
      if (footer != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
          child: AppText(
            footer!,
            variant: .caption,
            tone: .secondary,
            maxLines: 3,
          ),
        ),
    ],
  );
}

/// Một hàng trong [AgentGroup]: tiêu đề (+ dòng phụ) bên trái, [trailing] bên phải.
/// Có [onTap] thì cả hàng bấm được.
class AgentGroupRow extends StatelessWidget {
  const AgentGroupRow({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.titleColor,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppText.raw(
                    title,
                    variant: .body,
                    textColor: titleColor,
                    maxLines: 2,
                  ),
                  if (subtitle != null)
                    AppText.raw(
                      subtitle!,
                      variant: .caption,
                      tone: .secondary,
                      maxLines: 2,
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    ),
  );
}
