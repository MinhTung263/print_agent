/// Khu vực của trạm in ("Bếp", "Quầy bar"...) và các quy tắc dự phòng theo khu vực.
///
/// Trạm tự khai `zone` trong thông tin trạm; trống = chưa phân khu vực.
abstract final class AgentZone {
  /// Khu vực trạm [info] tự khai (đã cắt khoảng trắng); trống = chưa phân.
  static String of(Map<Object?, Object?> info) =>
      info['zone']?.toString().trim() ?? '';

  /// Hai khu vực là một (không phân biệt hoa thường); khu vực trống không khớp gì.
  static bool same(String a, String b) =>
      a.isNotEmpty && a.toLowerCase() == b.toLowerCase();

  /// Trạm tốt nhất của khu vực [zone] để nhận phiếu: đang trực tuyến, CÙNG khu vực,
  /// có máy in tích hợp sẵn sàng, và (nếu có [allowed]) nằm trong tập đó. Ưu tiên
  /// cùng khổ giấy [paper] (nếu biết), rồi hạng `rank` cao hơn, rồi mã nhỏ hơn.
  static Map<Object?, Object?>? bestBuiltIn({
    required String zone,
    required Iterable<Map<Object?, Object?>> online,
    String? excludeId,
    String? paper,
    Set<String>? allowed,
  }) {
    if (zone.trim().isEmpty) return null;
    final candidates = [
      for (final s in online)
        if ('${s['id']}' != excludeId &&
            same(zone, of(s)) &&
            (allowed == null || allowed.contains('${s['id']}')) &&
            s['builtIn'] is Map &&
            (s['builtIn'] as Map)['ready'] != false)
          s,
    ];
    if (candidates.isEmpty) return null;
    int rank(Map<Object?, Object?> s) =>
        s['rank'] is int ? s['rank'] as int : 0;
    bool paperMatch(Map<Object?, Object?> s) =>
        paper != null && (s['builtIn'] as Map)['paper']?.toString() == paper;
    candidates.sort((a, b) {
      final p = (paperMatch(b) ? 1 : 0) - (paperMatch(a) ? 1 : 0);
      if (p != 0) return p;
      final r = rank(b) - rank(a);
      return r != 0 ? r : '${a['id']}'.compareTo('${b['id']}');
    });
    return candidates.first;
  }

  /// Trạm dự phòng cùng khu vực cho trạm [lost] vừa tắt, để lệnh in dành cho máy in
  /// tích hợp của trạm đó đi qua trạm khác: trạm đang trực tuyến, CÙNG khu vực, có
  /// máy in tích hợp sẵn sàng. Ưu tiên cùng khổ giấy, rồi hạng cao hơn (`rank`), rồi
  /// mã nhỏ hơn. `null` khi trạm [lost] chưa phân khu vực hoặc không có trạm nào hợp.
  static Map<Object?, Object?>? builtInBackup({
    required Map<Object?, Object?> lost,
    required Iterable<Map<Object?, Object?>> online,
  }) {
    final lostPaper = lost['builtIn'] is Map
        ? (lost['builtIn'] as Map)['paper']?.toString()
        : null;
    return bestBuiltIn(
      zone: of(lost),
      online: online,
      excludeId: lost['id']?.toString(),
      paper: lostPaper,
    );
  }
}
