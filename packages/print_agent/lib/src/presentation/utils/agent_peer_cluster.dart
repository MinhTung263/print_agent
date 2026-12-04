import 'package:flutter/material.dart';
import 'package:print_agent/src/presentation/agent_widgets.dart';
import 'package:print_agent/src/presentation/kit/kit.dart';

import 'package:print_agent/src/agent_domain.dart';
import 'package:print_agent/src/presentation/utils/agent_peer_node.dart';
import 'package:print_agent/src/presentation/utils/agent_peer_printer_toggle.dart';
import 'package:print_agent/src/presentation/widgets/sheets/agent_printer_detail_sheet.dart';

/// Một máy Agent (khác máy này) trên sơ đồ: thông tin trạm + lúc thấy cuối
/// (`null` = đang trực tuyến).
typedef AgentPeerEntry = ({Map<Object?, Object?> info, DateTime? offlineSince});

/// Mọi Agent đã biết + đang trực tuyến: trực tuyến dùng thông tin mới nhất, đã tắt
/// vẫn hiện (ngoại tuyến + lần thấy cuối). Gọi trong Obx (đọc [KnownAgents]).
List<AgentPeerEntry> agentPeerEntries(List<Map<Object?, Object?>> online) {
  final known = KnownAgents.items.toList();
  // Thứ tự người dùng tự sắp ([AgentMapLayout]) — đọc Rx để Obx theo dõi.
  final order = AgentMapLayout.agents.toList();
  final onlineById = {
    for (final a in online)
      if (a['id'] case final String id) id: a,
  };
  final entries = <AgentPeerEntry>[
    for (final k in known)
      onlineById[k.id] != null
          ? (info: onlineById[k.id]!, offlineSince: null)
          : (info: k.info, offlineSince: k.lastSeenAt),
    for (final a in online)
      if (!known.any((k) => k.id == a['id'])) (info: a, offlineSince: null),
  ];
  // Danh sách gọn để dễ chọn: Agent đang bật lên trước (mới thấy lần cuối trước hơn nữa),
  // Agent đã tắt xuống sau, và ẩn Agent tắt quá [_hideOfflineAfter] (vẫn được nhớ tới khi quên).
  // Thứ tự tự sắp của người dùng vẫn được tôn trọng giữa các Agent cùng nhóm.
  final now = DateTime.now();
  final visible = [
    for (final e in entries)
      if (e.offlineSince == null ||
          now.difference(e.offlineSince!) < _hideOfflineAfter)
        e,
  ];
  final sorted = AgentMapLayout.sorted(
    visible,
    order,
    (e) => '${e.info['id']}',
  );
  final live = [
    for (final e in sorted)
      if (e.offlineSince == null) e,
  ];
  final offline = [
    for (final e in sorted)
      if (e.offlineSince != null) e,
  ]..sort((a, b) => b.offlineSince!.compareTo(a.offlineSince!));
  return [...live, ...offline];
}

/// Khu vực ("Bếp", "Quầy bar"...) trạm [info] tự khai; trống = chưa phân.
String agentZoneOf(Map<Object?, Object?> info) =>
    info['zone']?.toString().trim() ?? '';

/// Gom các trạm CÙNG khu vực cạnh nhau: khu vực xếp theo tên, "chưa phân" ở cuối;
/// trong mỗi khu vực giữ nguyên thứ tự cũ (bật trước, thứ tự tự sắp). Không trạm
/// nào có khu vực thì trả nguyên danh sách.
List<AgentPeerEntry> agentGroupByZone(List<AgentPeerEntry> entries) {
  if (entries.every((e) => agentZoneOf(e.info).isEmpty)) return entries;
  final zones = <String>{for (final e in entries) agentZoneOf(e.info)}.toList()
    ..sort((a, b) {
      if (a.isEmpty != b.isEmpty) return a.isEmpty ? 1 : -1;
      return a.toLowerCase().compareTo(b.toLowerCase());
    });
  return [
    for (final z in zones)
      for (final e in entries)
        if (agentZoneOf(e.info) == z) e,
  ];
}

/// Agent đã tắt quá lâu thì thôi hiện trên sơ đồ.
const Duration _hideOfflineAfter = Duration(days: 1);

/// Agent + các máy in nó đang kết nối (vùng "Máy Agent" trên sơ đồ). [using]
/// (máy bán hàng): máy in tích hợp của Agent đang dùng trên máy này không.
AgentMapCluster agentPeerCluster(AgentPeerEntry e, {bool? using}) =>
    AgentMapCluster(
      zone: agentZoneOf(e.info),
      agent: agentPeerNode(e.info, offlineSince: e.offlineSince),
      printers: agentPeerPrinterNodes(
        e.info,
        offline: e.offlineSince != null,
        using: using,
      ),
    );

/// Máy in Agent báo: LAN / USB / tích hợp + địa chỉ. Agent tắt: xám (trạng
/// thái lần cuối không còn chắc đúng). Báo có máy in tích hợp mà danh sách
/// chưa có (Agent chưa dò) thì thêm một nút.
List<AgentMapNode> agentPeerPrinterNodes(
  Map<Object?, Object?> info, {
  required bool offline,
  required bool? using,
}) => [
  for (final p in agentPeerPrinterMaps(info))
    _peerPrinterNode(
      p,
      offline: offline,
      using: using,
      // Bấm máy in: xem chi tiết (IP, MAC, mã...) + bật / tắt nhận lệnh từ
      // xa khi trạm in đang trực tuyến.
      onTap: agentShowPrinterDetail(
        AgentPrinterDetail(
          name: p['name']?.toString() ?? '',
          kind: p['kind']?.toString() ?? 'lan',
          state: offline
              ? AgentPrinterDetailState.stationOff
              : p['on'] == false
              ? AgentPrinterDetailState.paused
              : (p['ok'] == true
                    ? AgentPrinterDetailState.ready
                    : AgentPrinterDetailState.notReady),
          on: p['on'] != false,
          address: p['addr']?.toString(),
          mac: p['mac']?.toString(),
          id: p['id'],
          paper: p['kind'] == 'builtin' && info['builtIn'] is Map
              ? (info['builtIn'] as Map)['paper']?.toString()
              : null,
          station: AgentIdentity.ofStation(info),
          onToggle: offline ? null : agentPeerPrinterToggle(info, p),
          onTestPrint: offline
              ? null
              : () => PrintAgentUi.station.testPrintPeer(info, p),
        ),
      ),
    ),
];

/// Máy in Agent [info] báo (kèm máy in tích hợp nếu danh sách chưa có), theo thứ
/// tự người dùng tự sắp ([AgentMapLayout]).
List<Map<Object?, Object?>> agentPeerPrinterMaps(Map<Object?, Object?> info) {
  final printers = info['printers'];
  final names = [
    if (printers is Map && printers['names'] is List)
      for (final p in printers['names'] as List)
        if (p is Map) p,
  ];
  final builtIn = info['builtIn'];
  final all = <Map<Object?, Object?>>[
    if (builtIn is Map && !names.any((p) => p['kind'] == 'builtin'))
      {
        'name': LocaleKeys.printerSetting_agentBuiltInPrinter.tr,
        'kind': 'builtin',
        'ok': builtIn['ready'] != false,
      },
    ...names,
  ];
  final order = AgentMapLayout.printers['${info['id']}'] ?? const <String>[];
  return AgentMapLayout.sorted(all, order, agentPeerPrinterKey);
}

/// Khoá máy in Agent báo (để sắp thứ tự trên sơ đồ).
String agentPeerPrinterKey(Map<Object?, Object?> p) =>
    AgentMapLayout.printerKey(
      kind: p['kind'],
      address: p['addr'],
      name: p['name'],
    );

AgentMapNode _peerPrinterNode(
  Map<Object?, Object?> p, {
  required bool offline,
  required bool? using,
  VoidCallback? onTap,
}) {
  final kind = p['kind'];
  final off = p['on'] == false;
  return AgentMapNode(
    icon: switch (kind) {
      'usb' => Icons.usb_rounded,
      'builtin' => Icons.point_of_sale_rounded,
      _ => Icons.print_rounded,
    },
    title: p['name']?.toString() ?? '',
    lines: [
      if (off)
        AgentMapLine(
          LocaleKeys.printerSetting_agentPrinterOffState.tr,
          icon: Icons.block_rounded,
        ),
      switch (kind) {
        'usb' => const AgentMapLine('USB', icon: Icons.usb_rounded),
        'builtin' => AgentMapLine(
          using == null
              ? LocaleKeys.printerSetting_agentBuiltIn.tr
              : (using
                    ? LocaleKeys.printerSetting_agentBuiltInInUse.tr
                    : LocaleKeys.printerSetting_agentBuiltInNotUsed.tr),
          icon: Icons.point_of_sale_rounded,
        ),
        // IP xem ở bảng máy in của trạm in (bấm vào trạm in).
        _ => const AgentMapLine('LAN', icon: Icons.lan_outlined),
      },
    ],
    state: offline || off
        ? AgentLinkState.inactive
        : (p['ok'] == true
              ? AgentLinkState.connected
              : AgentLinkState.disconnected),
    onTap: onTap,
    // Agent bản cũ: biểu tượng "cần cập nhật"; còn lại: xem chi tiết.
    tapIcon: agentPeerIsOldVersion(p)
        ? Icons.system_update_alt_rounded
        : Icons.info_outline_rounded,
  );
}
