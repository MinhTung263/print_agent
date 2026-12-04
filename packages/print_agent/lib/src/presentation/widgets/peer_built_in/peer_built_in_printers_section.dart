import 'dart:async';

import 'package:flutter/material.dart';
import 'package:print_agent/src/agent_domain.dart';
import 'package:print_agent/src/domain/agent_zone.dart';
import 'package:print_agent/src/presentation/kit/kit.dart';
import 'peer_built_in_printer_tile.dart';

/// Mục "Máy in tích hợp của máy Agent": các máy in tích hợp của Agent trong
/// công ty, mỗi máy một thẻ bật / tắt riêng. Tự hỏi Agent trực tuyến khi mở để
/// phát hiện máy mới. Không có máy nào thì ẩn.
class PeerBuiltInPrintersSection extends StatefulWidget {
  const PeerBuiltInPrintersSection({super.key, this.header});

  /// Tiêu đề mục (mặc định chữ thường đậm); màn danh sách máy in truyền tiêu đề
  /// kiểu mục của danh sách.
  final Widget? header;

  @override
  State<PeerBuiltInPrintersSection> createState() =>
      _PeerBuiltInPrintersSectionState();
}

class _PeerBuiltInPrintersSectionState
    extends State<PeerBuiltInPrintersSection> {
  @override
  void initState() {
    super.initState();
    // Sau khung hình đầu: đổi danh sách (Rx) giữa lúc dựng làm Obx báo lỗi.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      PeerBuiltInPrinters.ensureLoaded();
      unawaited(PrintAgentUi.station.refreshPeerBuiltIns());
    });
  }

  @override
  Widget build(BuildContext context) {
    // Agent bật / tắt → "Trực tuyến / Ngoại tuyến" đổi ngay trên thẻ.
    return ValueListenableBuilder<List<Map<Object?, Object?>>>(
      valueListenable: PrintAgentUi.station.relay.stations,
      builder: (_, _, _) => Obx(() {
        final printers = PeerBuiltInPrinters.items.toList();
        KnownAgents.items.length; // đọc Rx: khu vực đổi thì dựng lại
        if (printers.isEmpty) return const SizedBox.shrink();
        return AppColumn(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.sm,
          children: [
            widget.header ??
                const AppText(
                  LocaleKeys.printerSetting_stationBuiltInSection,
                  variant: .title,
                ),
            ..._byZone(printers),
          ],
        );
      }),
    );
  }

  /// Máy in tích hợp gom theo khu vực của trạm (Bếp, Quầy bar...); không trạm nào
  /// có khu vực thì giữ danh sách phẳng. "Chưa phân khu vực" ở cuối.
  List<Widget> _byZone(List<PeerBuiltInPrinter> printers) {
    String zoneOf(PeerBuiltInPrinter p) {
      final info = KnownAgents.items
          .where((k) => k.id == p.stationId)
          .firstOrNull
          ?.info;
      return info == null ? '' : AgentZone.of(info);
    }

    final zones = {for (final p in printers) p: zoneOf(p)};
    if (zones.values.every((z) => z.isEmpty)) {
      return [for (final p in printers) PeerBuiltInPrinterTile(printer: p)];
    }
    final names = zones.values.toSet().toList()
      ..sort((a, b) {
        if (a.isEmpty != b.isEmpty) return a.isEmpty ? 1 : -1;
        return a.toLowerCase().compareTo(b.toLowerCase());
      });
    return [
      for (final z in names) ...[
        AppText.raw(
          z.isEmpty ? LocaleKeys.printerSetting_agentZoneNone.tr : z,
          variant: .caption,
          tone: .secondary,
        ),
        for (final p in printers)
          if (zones[p] == z) PeerBuiltInPrinterTile(printer: p),
      ],
    ];
  }
}
