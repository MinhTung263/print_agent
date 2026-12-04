import '../../data/agent_service.dart';
import '../../domain/agent_failover.dart';
import '../../domain/agent_primary.dart';
import 'agent_peer_cluster.dart';

/// Vai trò của một trạm in trong mạng quán.
enum AgentPeerRole {
  /// Trạm chính: canh máy in dày, in đơn tự động.
  primary,

  /// Trạm dự phòng: lên làm chính khi trạm chính mất.
  standby,

  /// Đang tắt / mất kết nối.
  offline,
}

/// Máy in một trạm in khác đang kết nối.
class AgentPeerPrinter {
  const AgentPeerPrinter({
    required this.name,
    required this.kind,
    this.address,
    required this.ready,
    required this.paused,
    this.raw = const {},
  });

  /// Mục `printers.names` gốc Agent báo — dùng để in thử qua kênh relay.
  final Map<Object?, Object?> raw;

  final String name;

  /// `lan` / `usb` / `builtin`.
  final String kind;
  final String? address;
  final bool ready;
  final bool paused;
}

/// Một trạm in KHÁC trong quán: tên, vai trò (chính / dự phòng / đã tắt) và các
/// máy in nó đang kết nối — để Agent này thấy "ai đang giữ máy in nào".
class AgentPeerSummary {
  const AgentPeerSummary({
    required this.id,
    required this.name,
    required this.role,
    required this.printers,
    this.offlineSince,
    this.device,
    this.info = const {},
    this.zone = '',
  });

  /// Khu vực trạm đó tự khai (trống = chưa phân).
  final String zone;

  /// Thông tin trạm gốc (bản ghi `relay.stations`), để in thử máy in của trạm.
  final Map<Object?, Object?> info;

  final String id;
  final String name;
  final AgentPeerRole role;
  final List<AgentPeerPrinter> printers;

  /// Lúc thấy cuối khi [role] là [AgentPeerRole.offline].
  final DateTime? offlineSince;

  /// Loại máy ("Máy tính", "Android"...) nếu biết.
  final String? device;
}

/// Các trạm in khác (đang bật + đã tắt) cho màn hình. [online]: trạm đang trực
/// tuyến (`relay.stations`). [selfId] / [selfRank] / [selfNets]: máy này, để xác
/// định ai là trạm chính trong cùng mạng. Gọi trong Obx (đọc `KnownAgents`).
List<AgentPeerSummary> agentPeerSummaries({
  required List<Map<Object?, Object?>> online,
  required String selfId,
  Set<String> selfNets = const {},
  int? selfRank,
}) {
  final rank = selfRank ?? AgentService.rank;
  final stations = [
    ...online,
    {'id': selfId, 'rank': rank, 'net': selfNets.toList()},
  ];
  final entries = [
    for (final e in agentPeerEntries(online))
      if ('${e.info['id']}' != selfId) e,
  ];
  return [
    for (final e in entries)
      AgentPeerSummary(
        id: '${e.info['id']}',
        name: AgentFailover.nameOf(e.info),
        offlineSince: e.offlineSince,
        info: e.info,
        zone: e.info['zone']?.toString().trim() ?? '',
        role: e.offlineSince != null
            ? AgentPeerRole.offline
            : (_isPrimary(e.info, stations)
                  ? AgentPeerRole.primary
                  : AgentPeerRole.standby),
        printers: [
          for (final p in agentPeerPrinterMaps(e.info))
            AgentPeerPrinter(
              name: p['name']?.toString() ?? '',
              kind: p['kind']?.toString() ?? 'lan',
              address: p['addr']?.toString(),
              ready: p['ok'] == true,
              paused: p['on'] == false,
              raw: p,
            ),
        ],
      ),
  ];
}

bool _isPrimary(
  Map<Object?, Object?> info,
  List<Map<Object?, Object?>> stations,
) {
  final r = info['rank'];
  // Trạm bản cũ không báo hạng: không tham gia bầu, coi như chính.
  if (r is! int) return true;
  return AgentPrimary.isPrimary(
    selfId: '${info['id']}',
    selfRank: r,
    selfNets: AgentFailover.netsOf(info),
    stations: stations,
  );
}
