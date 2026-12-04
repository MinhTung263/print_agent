import 'package:flutter/material.dart';
import 'package:print_agent/print_agent.dart';

import '../../agent/desktop_agent.dart';
import '../agent_theme.dart';
import '../../update/agent_updater.dart';
import '../../update/app_version.dart';
import 'update_card.dart';
import '../glass/glass_list.dart';
import '../glass/glass_tokens.dart';
import 'desktop_peer_stations.dart';
import 'desktop_printer_list.dart';
import 'first_run_guide.dart';

/// Bố cục màn chính của app máy tính, kiểu System Settings của macOS / iPad:
/// thanh bên trái chọn mục (Tổng quan · In theo chức năng · Sơ đồ · Cài đặt),
/// bên phải là nội dung của mục đó với tiêu đề lớn.
class DesktopPageLayout extends StatefulWidget {
  const DesktopPageLayout({
    super.key,
    required this.parts,
    required this.agent,
    this.banner,
    this.updater,
  });

  /// Có bản mới thì báo ngay ở Tổng quan (không phải mở Cài đặt mới thấy).
  final AgentUpdater? updater;

  final AgentPageParts parts;
  final DesktopAgent agent;

  /// Cảnh báo cần thấy ngay (VD chưa cấp quyền mạng nội bộ).
  final Widget? banner;

  @override
  State<DesktopPageLayout> createState() => _DesktopPageLayoutState();
}

enum _Tab { overview, routing, diagram, settings }

class _DesktopPageLayoutState extends State<DesktopPageLayout> {
  _Tab _tab = _Tab.overview;

  static const double _contentMax = 880;
  static const double _twoColumnsFrom = 860;
  static const double _railBelow = 760;

  @override
  Widget build(BuildContext context) {
    final p = widget.parts;
    final items = [
      const _NavItem(
        _Tab.overview,
        'Tổng quan',
        Icons.dashboard_rounded,
        Color(0xFF0074BD),
      ),
      if (p.routing != null)
        const _NavItem(
          _Tab.routing,
          'In theo chức năng',
          Icons.tune_rounded,
          Color(0xFFFF9500),
        ),
      if (p.jobLog != null && p.mapCard != null)
        const _NavItem(
          _Tab.diagram,
          'Sơ đồ',
          Icons.hub_rounded,
          Color(0xFF8443F7),
        ),
      const _NavItem(
        _Tab.settings,
        'Cài đặt',
        Icons.settings_rounded,
        Color(0xFF8E8E93),
      ),
    ];
    final active = items.any((t) => t.tab == _tab) ? _tab : _Tab.overview;
    final title = items.firstWhere((t) => t.tab == active).label;
    return LayoutBuilder(
      builder: (context, c) {
        final rail = c.maxWidth < _railBelow;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Sidebar(
              items: items,
              value: active,
              compact: rail,
              onChanged: (t) => setState(() => _tab = t),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(rail ? 12 : 8, 4, 20, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _contentMax),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: AgentColors.text,
                            ),
                          ),
                        ),
                        if (widget.banner != null) ...[widget.banner!, _gap],
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          switchInCurve: Curves.easeOutCubic,
                          child: KeyedSubtree(
                            key: ValueKey(active),
                            child: _content(active, p),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _content(_Tab tab, AgentPageParts p) => switch (tab) {
    _Tab.overview => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_updateNotice(), _overview(p)],
    ),
    _Tab.routing => _stack([?p.routing]),
    _Tab.diagram => _stack([?p.mapCard]),
    _Tab.settings => _stack([
      ?p.stats,
      _accountGroup(),
      ...p.extras,
      _aboutGroup(),
    ]),
  };

  Widget _overview(AgentPageParts p) {
    final lists = p.jobLog == null
        ? [p.map]
        : [const DesktopPrinterList(), const DesktopPeerStations(), p.jobLog!];
    return LayoutBuilder(
      builder: (context, c) {
        final top = [
          _updateNotice(),
          p.toggle,
          FirstRunGuide(agent: widget.agent),
        ];
        if (c.maxWidth < _twoColumnsFrom || p.doctor == null) {
          return _stack([...top, ...lists, ?p.doctor]);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _stack(top),
            _gap,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: _stack(lists)),
                const SizedBox(width: 16),
                Expanded(flex: 4, child: p.doctor!),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _updateNotice() {
    final u = widget.updater;
    if (u == null || !u.enabled) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: u,
      builder: (_, _) => switch (u.stage) {
        UpdateStage.ready ||
        UpdateStage.manual ||
        UpdateStage.downloading ||
        UpdateStage.installing => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: UpdateCard(updater: u),
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }

  Widget _accountGroup() {
    final c = widget.agent.config;
    return GlassGroup(
      title: 'TÀI KHOẢN',
      children: [
        GlassRow(
          icon: Icons.storefront_rounded,
          iconColor: AgentColors.primary,
          title: 'Cửa hàng',
          value: c.companyName.isEmpty ? '—' : c.companyName,
        ),
        GlassRow(
          icon: Icons.person_rounded,
          iconColor: const Color(0xFF8443F7),
          title: 'Người dùng',
          value: c.userName.isEmpty ? '—' : c.userName,
        ),
        GlassRow(
          icon: Icons.logout_rounded,
          iconColor: const Color(0xFFFF3B30),
          titleColor: const Color(0xFFFF3B30),
          title: 'Đăng xuất',
          trailing: const SizedBox.shrink(),
          onTap: _confirmLogout,
        ),
      ],
    );
  }

  Widget _aboutGroup() => GlassGroup(
    title: 'GIỚI THIỆU',
    children: [
      GlassRow(
        icon: Icons.info_rounded,
        iconColor: const Color(0xFF8E8E93),
        title: 'Phiên bản',
        value: AppVersion.current?.toString() ?? 'Bản thử nghiệm',
        subtitle: AppVersion.current == null
            ? 'Chạy từ mã nguồn nên không có tự cập nhật'
            : null,
      ),
    ],
  );

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đăng xuất?'),
        content: const Text(
          'Trạm in sẽ dừng nhận lệnh in cho đến khi bạn đăng nhập lại.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Huỷ'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Đăng xuất',
              style: TextStyle(color: Color(0xFFFF3B30)),
            ),
          ),
        ],
      ),
    );
    if (ok == true) await widget.agent.logout();
  }

  static const _gap = SizedBox(height: 16);

  Widget _stack(List<Widget> items) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < items.length; i++) ...[if (i > 0) _gap, items[i]],
    ],
  );
}

class _NavItem {
  const _NavItem(this.tab, this.label, this.icon, this.tint);

  final _Tab tab;
  final String label;
  final IconData icon;
  final Color tint;
}

/// Thanh bên trái: mục đang chọn là viên xanh nhạt, chữ xanh. Cửa sổ hẹp thu
/// thành cột biểu tượng.
class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.items,
    required this.value,
    required this.compact,
    required this.onChanged,
  });

  final List<_NavItem> items;
  final _Tab value;
  final bool compact;
  final ValueChanged<_Tab> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: compact ? 68 : 232,
    child: ListView(
      padding: EdgeInsets.fromLTRB(compact ? 10 : 16, 8, compact ? 6 : 8, 16),
      children: [
        for (final t in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: _SidebarTile(
              item: t,
              selected: t.tab == value,
              compact: compact,
              onTap: () => onChanged(t.tab),
            ),
          ),
      ],
    ),
  );
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.item,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AgentColors.primary : AgentColors.text;
    final tile = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 44,
          padding: EdgeInsets.symmetric(horizontal: compact ? 0 : 12),
          decoration: BoxDecoration(
            color: selected
                ? AgentColors.primary.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(GlassRadius.control),
          ),
          child: Row(
            mainAxisAlignment: compact
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: item.tint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(item.icon, size: 18, color: Colors.white),
              ),
              if (!compact) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: color,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return compact ? Tooltip(message: item.label, child: tile) : tile;
  }
}
