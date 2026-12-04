import 'dart:convert';

import 'package:get/get.dart';

import '../domain/agent_zone.dart';
import '../print_agent_module.dart';

/// "Khu vực nhận phiếu" theo chức năng: chức năng (Chế biến, Huỷ món...) → khu vực
/// (Bếp, Quầy bar...). Khi in chức năng đó, app chọn MỘT trạm đang bật trong khu vực
/// để in (trạm tắt thì sang trạm khác cùng khu vực) — không in ra mọi trạm của khu vực.
///
/// Lưu trên máy theo công ty; chưa có chức năng nào được gán thì mọi thứ chạy như cũ.
abstract final class AgentZoneRoutes {
  static const String _key = 'print_zone_routes';

  /// Giá trị chức năng ([AgentPrintFunction.value]) → khu vực.
  static final RxMap<int, String> routes = <int, String>{}.obs;

  static String? _loadedFor;

  static String get _storageKey =>
      '${_key}_${PrintAgentModule.host.companyKey}';

  /// Nạp cấu hình của công ty hiện tại (nạp lại khi đổi công ty).
  static void ensureLoaded() {
    final company = PrintAgentModule.host.companyKey;
    if (_loadedFor == company) return;
    _loadedFor = company;
    final loaded = <int, String>{};
    try {
      final raw = PrintAgentModule.host.storage.get(_storageKey);
      if (raw is String && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            final fn = int.tryParse('$k');
            final zone = '$v'.trim();
            if (fn != null && zone.isNotEmpty) loaded[fn] = zone;
          });
        }
      }
    } catch (_) {}
    routes
      ..clear()
      ..addAll(loaded);
  }

  /// Khu vực nhận chức năng [functionValue]; `null` = không gán (in như cũ).
  static String? zoneOf(int functionValue) {
    ensureLoaded();
    return routes[functionValue];
  }

  /// Gán / bỏ ([zone] rỗng hoặc `null`) khu vực cho chức năng [functionValue].
  static Future<void> set(int functionValue, String? zone) async {
    ensureLoaded();
    final z = zone?.trim() ?? '';
    if (z.isEmpty) {
      routes.remove(functionValue);
    } else {
      routes[functionValue] = z;
    }
    await PrintAgentModule.host.storage.put(
      _storageKey,
      jsonEncode({for (final e in routes.entries) '${e.key}': e.value}),
    );
  }

  /// Trạm nhận phiếu của chức năng [functionValue] trong số [online]: trạm tốt nhất
  /// của khu vực đã gán, chỉ xét các trạm trong [allowed] (đã bật dùng máy in tích
  /// hợp). `null` khi chức năng chưa gán khu vực hoặc khu vực chưa có trạm nào dùng được.
  static String? stationFor(
    int functionValue, {
    required Iterable<Map<Object?, Object?>> online,
    required Set<String> allowed,
  }) {
    final zone = zoneOf(functionValue);
    if (zone == null) return null;
    final best = AgentZone.bestBuiltIn(
      zone: zone,
      online: online,
      allowed: allowed,
    );
    return best == null ? null : '${best['id']}';
  }
}
