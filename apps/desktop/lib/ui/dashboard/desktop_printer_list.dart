import 'package:flutter/material.dart';
import 'package:get/get.dart' show Obx;
import 'package:print_agent/print_agent.dart';

import '../agent_theme.dart';
import '../glass/glass_surface.dart';
import '../glass/glass_tokens.dart';

/// Danh sách máy in của trạm: mỗi máy một hàng, nhìn là biết máy nào dùng được.
/// Bấm một hàng để xem chi tiết / bật tắt / kết nối lại (cùng bảng với sơ đồ).
class DesktopPrinterList extends StatelessWidget {
  const DesktopPrinterList({super.key});

  @override
  Widget build(BuildContext context) {
    final station = PrintAgentUi.station;
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Obx(() {
        final off = AgentPrinterSwitches.off.toSet();
        final items = station.watchdog.statuses.toList();
        final rows = [for (final s in items) _Row(status: s, off: off)];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(count: items.length),
            if (rows.isEmpty)
              const _Empty()
            else
              for (var i = 0; i < rows.length; i++) ...[
                // Không kẻ dưới tiêu đề; giữa các máy in: thụt thẳng với tên, chừa
                // lề phải — không chạm mép thẻ.
                if (i > 0) const GlassDivider(indent: 68, endIndent: 16),
                rows[i],
              ],
          ],
        );
      }),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            count == 0 ? 'Máy in' : 'Máy in ($count)',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AgentColors.text,
            ),
          ),
        ),
        if (PrintAgentUi.onAddPrinter != null)
          TextButton.icon(
            onPressed: () => PrintAgentUi.onAddPrinter!(),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('Thêm máy in'),
            style: TextButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(24, 16, 24, 32),
    child: Column(
      children: [
        Icon(Icons.print_disabled_outlined, size: 40, color: AgentColors.muted),
        SizedBox(height: 10),
        Text(
          'Chưa có máy in nào',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AgentColors.text,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Bấm "Thêm máy in" để chọn máy in của quán.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AgentColors.textSecondary),
        ),
      ],
    ),
  );
}

enum _Level { ready, paused, lost, checking }

class _Row extends StatelessWidget {
  const _Row({required this.status, required this.off});

  final AgentPrinterStatus<AgentPrinterRef> status;
  final Set<String> off;

  static const _green = Color(0xFF34C759);
  static const _red = Color(0xFFFF3B30);
  static const _grey = Color(0xFF8E8E93);

  @override
  Widget build(BuildContext context) {
    final p = status.printer;
    final paused = off.contains(AgentPrinterSwitches.keyOf(p));
    final level = paused
        ? _Level.paused
        : switch (status.state) {
            AgentPrinterState.connected => _Level.ready,
            AgentPrinterState.checking => _Level.checking,
            _ => _Level.lost,
          };
    final (label, color) = switch (level) {
      _Level.ready => ('Sẵn sàng', _green),
      _Level.paused => ('Đang tạm tắt', _grey),
      _Level.checking => ('Đang kiểm tra', _grey),
      _Level.lost =>
        status.state == AgentPrinterState.otherNetwork
            ? ('Khác mạng', _red)
            : ('Không kết nối được', _red),
    };
    final name = p.nameOrNull ?? p.refAddress ?? 'Máy in';
    final kind = switch (p.refKind) {
      AgentPrinterKind.usb => 'USB',
      AgentPrinterKind.bluetooth => 'Bluetooth',
      AgentPrinterKind.builtIn => 'Máy in của máy này',
      _ => 'Mạng LAN',
    };
    final addr = p.refAddress;
    final sub = (addr == null || addr.isEmpty || p.refKind == null)
        ? kind
        : '$kind · $addr';
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: agentPrinterDetailOpener(status),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  p.refKind == AgentPrinterKind.usb
                      ? Icons.usb_rounded
                      : Icons.print_rounded,
                  color: color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AgentColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AgentColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(GlassRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AgentColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
