import 'package:flutter/material.dart';
import 'package:print_agent/src/presentation/kit/kit.dart';

/// Bố cục màn Máy Agent:
/// - Điện thoại / màn hẹp: một cột cuộn (sơ đồ ở trên, cài đặt bên dưới).
/// - Tablet đủ rộng: 2 cột cuộn riêng, tỉ lệ 5 : 6 như Master–Detail
///   (ADAPTIVE_LAYOUT_GUIDELINES) — sơ đồ bên trái luôn trong tầm mắt, số liệu /
///   nhật ký lệnh in bên phải.
///
/// [top] (công tắc "Dùng máy này làm Agent") luôn ở ĐẦU vùng cuộn — điện thoại:
/// trên cả sơ đồ; tablet: đầu cột phải — để không bị các thẻ khác (Agent khác,
/// nhật ký...) đẩy xuống khuất.
class AgentLayout extends StatelessWidget {
  const AgentLayout({
    super.key,
    required this.top,
    required this.map,
    required this.side,
    this.phoneTabs = const [],
  });

  /// Điện thoại: chia màn dài thành các mục chuyển bằng thanh công tắc ở đầu (mỗi
  /// mục cuộn riêng) thay vì một cột cuộn rất dài. Rỗng = một cột như cũ. Tablet
  /// hai cột không dùng.
  final List<AgentLayoutTab> phoneTabs;

  final Widget top;
  final Widget map;
  final List<Widget> side;

  /// Bề rộng tối thiểu để chia 2 cột (tablet dọc hẹp vẫn dùng 1 cột).
  static const double _twoPaneMinWidth = 720;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final insets = context.pageInsets;
        if (!AppConfig.isTabletDevice() ||
            constraints.maxWidth < _twoPaneMinWidth) {
          if (phoneTabs.length > 1) return _PhoneTabs(tabs: phoneTabs);
          return SingleChildScrollView(
            padding: insets,
            child: AppColumn(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: ShareDimens.itemSpacing,
              children: [top, map, ...side],
            ),
          );
        }
        return AppRow(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: ShareDimens.itemSpacing,
          children: [
            Expanded(
              flex: 5,
              child: SingleChildScrollView(
                padding: insets.copyWith(right: 0),
                child: map,
              ),
            ),
            Expanded(
              flex: 6,
              child: SingleChildScrollView(
                padding: insets.copyWith(left: 0),
                child: AppColumn(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: ShareDimens.itemSpacing,
                  children: [top, ...side],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Một mục của thanh công tắc trên điện thoại.
class AgentLayoutTab {
  const AgentLayoutTab({
    required this.label,
    required this.icon,
    required this.children,
  });

  final String label;
  final IconData icon;
  final List<Widget> children;
}

/// Thanh công tắc (viên nhỏ, mục đang chọn nền xanh) + nội dung mục đó. Mỗi mục có
/// vùng cuộn riêng, giữ nguyên vị trí cuộn khi chuyển qua lại; mục đang ẩn dừng
/// animation.
class _PhoneTabs extends StatefulWidget {
  const _PhoneTabs({required this.tabs});

  final List<AgentLayoutTab> tabs;

  @override
  State<_PhoneTabs> createState() => _PhoneTabsState();
}

class _PhoneTabsState extends State<_PhoneTabs> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final insets = context.pageInsets;
    final index = _index.clamp(0, widget.tabs.length - 1);
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(insets.left, 8, insets.right, 4),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                for (var i = 0; i < widget.tabs.length; i++)
                  Expanded(
                    child: _Segment(
                      tab: widget.tabs[i],
                      selected: i == index,
                      onTap: () => setState(() => _index = i),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: index,
            children: [
              for (final t in widget.tabs)
                SingleChildScrollView(
                  padding: insets,
                  child: AppColumn(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: ShareDimens.itemSpacing,
                    children: t.children,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final AgentLayoutTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? AppColors.primaryBlueBase
        : Colors.black.withValues(alpha: 0.55);
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x1A000000),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(tab.icon, size: 18, color: color),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  tab.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
