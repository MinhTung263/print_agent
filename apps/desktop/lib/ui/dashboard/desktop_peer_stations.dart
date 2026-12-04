import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart' show Obx;
import 'package:print_agent/print_agent.dart';

import '../agent_theme.dart';
import '../glass/glass_surface.dart';
import '../glass/glass_tokens.dart';

/// "Trạm in khác trong quán": thấy các trạm in khác đang kết nối tới máy in nào,
/// ai là trạm chính, ai dự phòng, ai đã tắt. Kèm vai trò của chính máy này.
class DesktopPeerStations extends StatefulWidget {
  const DesktopPeerStations({super.key});

  @override
  State<DesktopPeerStations> createState() => _DesktopPeerStationsState();
}

class _DesktopPeerStationsState extends State<DesktopPeerStations> {
  Set<String> _nets = const {};

  @override
  void initState() {
    super.initState();
    PrintRelayLanServer.localIpv4s().then((ips) {
      if (mounted) setState(() => _nets = AgentPrimary.netsOf(ips));
    });
  }

  @override
  Widget build(BuildContext context) {
    final station = PrintAgentUi.station;
    return ValueListenableBuilder<List<Map<Object?, Object?>>>(
      valueListenable: station.relay.stations,
      builder: (_, online, _) => Obx(() {
        final peers = agentPeerSummaries(
          online: online,
          selfId: station.stationId,
          selfNets: _nets,
        );
        return GlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(
                primary: station.isPrimary.value,
                hasPeers: peers.isNotEmpty,
              ),
              if (peers.isEmpty) const _Empty() else ..._grouped(peers),
            ],
          ),
        );
      }),
    );
  }
}

/// Các trạm gom theo khu vực (Bếp, Quầy bar...) khi có trạm đã gán khu vực;
/// chưa trạm nào gán thì giữ danh sách phẳng như cũ. Khu vực xếp theo tên,
/// "Chưa phân khu vực" ở cuối; trong mỗi khu vực giữ thứ tự cũ (trạm bật trước).
List<Widget> _grouped(List<AgentPeerSummary> peers) {
  Widget block(int i, List<AgentPeerSummary> list) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // Dưới tiêu đề: kẻ suốt chiều ngang; giữa các trạm: thụt vào
      // thẳng với tên (sau biểu tượng 40 + khoảng cách 12).
      if (i > 0) const GlassDivider(indent: 68, endIndent: 16),
      _PeerBlock(peer: list[i]),
    ],
  );
  if (peers.every((p) => p.zone.isEmpty)) {
    return [for (var i = 0; i < peers.length; i++) block(i, peers)];
  }
  final byZone = <String, List<AgentPeerSummary>>{};
  for (final p in peers) {
    byZone.putIfAbsent(p.zone, () => []).add(p);
  }
  final zones = byZone.keys.toList()
    ..sort((a, b) {
      if (a.isEmpty != b.isEmpty) return a.isEmpty ? 1 : -1;
      return a.toLowerCase().compareTo(b.toLowerCase());
    });
  return [
    for (final z in zones) ...[
      _ZoneHeader(zone: z, peers: byZone[z]!),
      for (var i = 0; i < byZone[z]!.length; i++) block(i, byZone[z]!),
    ],
  ];
}

/// Tiêu đề một khu vực: tên + số trạm đang bật / tổng + số máy in.
class _ZoneHeader extends StatelessWidget {
  const _ZoneHeader({required this.zone, required this.peers});

  final String zone;
  final List<AgentPeerSummary> peers;

  @override
  Widget build(BuildContext context) {
    final online = peers.where((p) => p.role != AgentPeerRole.offline).length;
    final printers = peers.fold<int>(0, (n, p) => n + p.printers.length);
    return Container(
      color: const Color(0x08000000),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          const Icon(Icons.place_rounded, size: 16, color: AgentColors.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              zone.isEmpty ? 'Chưa phân khu vực' : zone,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AgentColors.textSecondary,
              ),
            ),
          ),
          Text(
            '$online/${peers.length} trạm · $printers máy in',
            style: const TextStyle(fontSize: 12.5, color: AgentColors.muted),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.primary, required this.hasPeers});

  final bool primary;
  final bool hasPeers;

  @override
  Widget build(BuildContext context) {
    // Một mình trong mạng thì máy này mặc nhiên là trạm chính.
    final (label, color) = primary
        ? ('Máy này: trạm chính', const Color(0xFF0074BD))
        : ('Máy này: trạm dự phòng', const Color(0xFF8443F7));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Trạm in khác trong quán',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AgentColors.text,
              ),
            ),
          ),
          _Chip(
            label: hasPeers ? label : 'Máy này: trạm duy nhất',
            color: color,
          ),
          const SizedBox(width: 4),
          // Đặt tên + khu vực của máy này (các máy khác thấy và gom theo khu vực).
          IconButton(
            tooltip: PrintAgentUi.station.zone.isEmpty
                ? 'Đặt tên và khu vực của máy này'
                : 'Khu vực: ${PrintAgentUi.station.zone} — bấm để đổi',
            onPressed: () => AgentNameSheet.show(),
            icon: const Icon(Icons.edit_location_alt_outlined, size: 20),
            color: AgentColors.muted,
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(16, 4, 16, 20),
    child: Text(
      'Chưa thấy trạm in nào khác. Khi quán có thêm trạm, nó hiện ở đây và tự '
      'thay máy này khi gặp sự cố để việc in không bị gián đoạn.',
      style: TextStyle(
        fontSize: 13,
        height: 1.4,
        color: AgentColors.textSecondary,
      ),
    ),
  );
}

class _PeerBlock extends StatelessWidget {
  const _PeerBlock({required this.peer});

  final AgentPeerSummary peer;

  static const _blue = Color(0xFF0074BD);
  static const _purple = Color(0xFF8443F7);
  static const _grey = Color(0xFF8E8E93);

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (peer.role) {
      AgentPeerRole.primary => ('Trạm chính', _blue),
      AgentPeerRole.standby => ('Dự phòng', _purple),
      AgentPeerRole.offline => ('Đã tắt / mất kết nối', _grey),
    };
    final offline = peer.role == AgentPeerRole.offline;
    final since = peer.offlineSince;
    final count = peer.printers.length;
    final sub = offline
        ? (since == null ? 'Không thấy' : 'Thấy lần cuối ${_ago(since)}')
        : (count == 0
              ? 'Chưa kết nối máy in nào'
              : 'Đang kết nối $count máy in');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.hub_rounded, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      peer.name,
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
                      style: const TextStyle(
                        fontSize: 13,
                        color: AgentColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _Chip(label: label, color: color),
            ],
          ),
          if (count > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0x0A000000),
                borderRadius: BorderRadius.circular(GlassRadius.control),
              ),
              child: Column(
                children: [
                  for (final p in peer.printers)
                    _PrinterLine(p, offline, peer.info),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'vừa xong';
    if (d.inMinutes < 60) return '${d.inMinutes} phút trước';
    if (d.inHours < 24) return '${d.inHours} giờ trước';
    return '${d.inDays} ngày trước';
  }
}

class _PrinterLine extends StatelessWidget {
  const _PrinterLine(this.p, this.offline, this.station);

  final AgentPeerPrinter p;
  final bool offline;
  final Map<Object?, Object?> station;

  @override
  Widget build(BuildContext context) {
    final color = offline || p.paused
        ? const Color(0xFF8E8E93)
        : (p.ready ? const Color(0xFF34C759) : const Color(0xFFFF3B30));
    final kind = switch (p.kind) {
      'usb' => 'USB',
      'builtin' => 'Máy in tích hợp',
      _ => p.address ?? 'Mạng LAN',
    };
    final state = offline
        ? ''
        : p.paused
        ? ' · tạm tắt'
        : (p.ready ? '' : ' · không kết nối được');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              p.name.isEmpty ? kind : p.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AgentColors.text,
              ),
            ),
          ),
          Text(
            '$kind$state',
            style: const TextStyle(
              fontSize: 13,
              color: AgentColors.textSecondary,
            ),
          ),
          // In thử qua trạm đó: chỉ khi trạm đang bật và máy in chưa tạm tắt.
          if (!offline && !p.paused && p.raw.isNotEmpty) ...[
            const SizedBox(width: 8),
            _TestButton(station: station, printer: p.raw),
          ],
        ],
      ),
    );
  }
}

/// "In thử": gửi một phiếu thử tới máy in của trạm khác (trạm đó in). Kết quả
/// hiện ngay trên nút vài giây.
class _TestButton extends StatefulWidget {
  const _TestButton({required this.station, required this.printer});

  final Map<Object?, Object?> station;
  final Map<Object?, Object?> printer;

  @override
  State<_TestButton> createState() => _TestButtonState();
}

class _TestButtonState extends State<_TestButton> {
  bool _busy = false;
  AgentTestPrintResult? _result;

  Future<void> _run() async {
    setState(() {
      _busy = true;
      _result = null;
    });
    AgentTestPrintResult r;
    try {
      r = await PrintAgentUi.station.testPrintPeer(
        widget.station,
        widget.printer,
      );
    } catch (_) {
      r = AgentTestPrintResult.failed;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = r;
    });
    await Future<void>.delayed(const Duration(seconds: 4));
    if (mounted) setState(() => _result = null);
  }

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (_result) {
      null => ('In thử', AgentColors.primary),
      AgentTestPrintResult.done => ('Đã in', const Color(0xFF34C759)),
      AgentTestPrintResult.held => ('Đang giữ lệnh', const Color(0xFF8E8E93)),
      AgentTestPrintResult.failed => ('Lỗi', const Color(0xFFFF3B30)),
      AgentTestPrintResult.offline => ('Trạm tắt', const Color(0xFFFF3B30)),
    };
    return TextButton(
      onPressed: _busy ? null : () => unawaited(_run()),
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 30),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        foregroundColor: color,
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      child: _busy
          ? const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(label),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(GlassRadius.pill),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    ),
  );
}
