import 'agent_zone.dart';

/// Agent (trạm in) bị mất kết nối mà không còn trạm nào khác trong mạng đó:
/// máy bán hàng đang mở app, cùng mạng và tới được máy in của Agent đó được hỏi
/// "bật làm Agent luôn không" để luồng in không đứt.
abstract final class AgentFailover {
  /// Agent phải mất liên tục chừng này mới tính là lỗi (rớt mạng chớp nhoáng,
  /// nối lại ngay thì không làm phiền ai).
  static const Duration debounce = Duration(seconds: 20);

  /// Mất quá lâu thì thôi không hỏi nữa (đã tắt hẳn / hết ca).
  static const Duration maxAge = Duration(minutes: 30);

  /// Tín hiệu "tắt chủ động" đến trước lúc mất trạng thái trực tuyến; cho lệch đồng hồ
  /// / mạng chậm chừng này.
  static const Duration goodbyeSlack = Duration(minutes: 2);

  /// Sau khi người dùng chọn "Để sau" cho một Agent, không hỏi lại trong chừng này.
  static const Duration snooze = Duration(hours: 8);

  /// Dải mạng Agent [info] báo (`net`).
  static Set<String> netsOf(Map<Object?, Object?> info) {
    final nets = info['net'];
    return {
      if (nets is List)
        for (final n in nets) '$n',
    };
  }

  /// Còn trạm nào đang trực tuyến cùng mạng với Agent [lost] không (kể cả trạm
  /// dự phòng đã lên làm chính) — còn thì luồng in vẫn chạy, không cần hỏi.
  static bool hasReplacement(
    Map<Object?, Object?> lost,
    Iterable<Map<Object?, Object?>> online,
  ) {
    final nets = netsOf(lost);
    final id = lost['id']?.toString();
    // Trạm đã phân khu vực (Bếp...): chỉ trạm CÙNG khu vực mới thay được — trạm
    // quầy bar còn sống không thay được máy in bếp. Chưa phân khu vực: như cũ.
    final zone = AgentZone.of(lost);
    for (final s in online) {
      if (s['id']?.toString() == id) continue;
      if (zone.isNotEmpty && !AgentZone.same(zone, AgentZone.of(s))) continue;
      if (netsOf(s).any(nets.contains)) return true;
    }
    return false;
  }

  /// Tên hiển thị của Agent [info] ("Quầy 1"; chưa đặt tên thì "Trạm in").
  static String nameOf(Map<Object?, Object?> info) {
    final name = info['name']?.toString().trim() ?? '';
    return name.isEmpty ? 'Trạm in' : name;
  }

  /// Máy in mạng LAN của Agent [info] (`printers.names` loại `lan`): địa chỉ + tên.
  static List<({String name, String address})> lanPrinters(
    Map<Object?, Object?> info,
  ) {
    final printers = info['printers'];
    final names = printers is Map ? printers['names'] : null;
    return [
      if (names is List)
        for (final p in names)
          if (p is Map &&
              p['kind'] == 'lan' &&
              p['addr'] is String &&
              (p['addr'] as String).trim().isNotEmpty)
            (
              name: p['name']?.toString() ?? '',
              address: (p['addr'] as String).trim(),
            ),
    ];
  }

  /// Agent mất đáng để hỏi đầu tiên, hoặc `null`.
  ///
  /// [lost]: Agent đã mất (mã → thông tin lần cuối + lúc mất). [online]: trạm
  /// đang trực tuyến. [selfNets]: dải mạng máy này. [snoozedUntil]: Agent đã "để sau".
  /// [goodbyes]: trạm đã báo tắt chủ động (mã → lúc báo).
  static Map<Object?, Object?>? pick({
    required Map<String, ({Map<Object?, Object?> info, DateTime lostAt})> lost,
    required Iterable<Map<Object?, Object?>> online,
    required Set<String> selfNets,
    required DateTime now,
    Map<String, DateTime> snoozedUntil = const {},
    Map<String, DateTime> goodbyes = const {},
  }) {
    final entries = lost.entries.toList()
      ..sort((a, b) => a.value.lostAt.compareTo(b.value.lostAt));
    for (final e in entries) {
      final age = now.difference(e.value.lostAt);
      if (age < debounce || age > maxAge) continue;
      if (snoozedUntil[e.key]?.isAfter(now) ?? false) continue;
      // Trạm tự báo tắt chủ động (hết ca, thoát app): không phải lỗi, không hỏi.
      final bye = goodbyes[e.key];
      if (bye != null && bye.isAfter(e.value.lostAt.subtract(goodbyeSlack))) {
        continue;
      }
      final info = e.value.info;
      final nets = netsOf(info);
      // Không biết mạng của Agent (bản cũ) hoặc khác mạng máy này: không chắc
      // máy này tới được máy in của nó.
      if (nets.isEmpty || !nets.any(selfNets.contains)) continue;
      if (lanPrinters(info).isEmpty) continue;
      if (hasReplacement(info, online)) continue;
      return info;
    }
    return null;
  }
}
