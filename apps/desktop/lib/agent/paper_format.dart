import 'paper_size.dart';

/// Loại khổ giấy theo cách in.
enum PaperKind {
  /// Cuộn nhiệt hoá đơn (K58, K80): chiều dài theo nội dung.
  roll,

  /// Tem nhãn nhỏ có chiều cao cố định (K40, K50, K60, K70).
  label,

  /// Tờ rời A0 đến A10: in qua driver của hệ điều hành.
  sheet,
}

/// Khổ giấy của mẫu in (`pageSize`) — đúng bảng của Tool In (BR-toolin-020).
///
/// Đây là kích thước bố cục mẫu in. Số điểm thật in ra do bề rộng đầu in của
/// máy in quyết định (xem [PaperFormat.headFor]); phiếu được co theo máy in.
class PaperFormat {
  const PaperFormat._(this.name, this.widthMm, this.heightMm, this.kind);

  /// Tên như mẫu in: `K80`, `A4`...
  final String name;
  final double widthMm;

  /// Chiều cao cố định (mm); `null` = theo nội dung (cuộn hoá đơn).
  final double? heightMm;
  final PaperKind kind;

  static const k40 = PaperFormat._('K40', 40, 30, PaperKind.label);
  static const k50 = PaperFormat._('K50', 50, 30, PaperKind.label);
  static const k58 = PaperFormat._('K58', 57, null, PaperKind.roll);
  static const k60 = PaperFormat._('K60', 60, 40, PaperKind.label);
  static const k70 = PaperFormat._('K70', 70, 30, PaperKind.label);

  /// Mặc định của Tool In khi mẫu in không ghi khổ.
  static const k80 = PaperFormat._('K80', 71, null, PaperKind.roll);

  static const a0 = PaperFormat._('A0', 841, 1189, PaperKind.sheet);
  static const a1 = PaperFormat._('A1', 594, 841, PaperKind.sheet);
  static const a2 = PaperFormat._('A2', 420, 594, PaperKind.sheet);
  static const a3 = PaperFormat._('A3', 297, 420, PaperKind.sheet);
  static const a4 = PaperFormat._('A4', 210, 297, PaperKind.sheet);
  static const a5 = PaperFormat._('A5', 148, 210, PaperKind.sheet);
  static const a6 = PaperFormat._('A6', 105, 148, PaperKind.sheet);
  static const a7 = PaperFormat._('A7', 74, 105, PaperKind.sheet);
  static const a8 = PaperFormat._('A8', 52, 74, PaperKind.sheet);
  static const a9 = PaperFormat._('A9', 37, 52, PaperKind.sheet);
  static const a10 = PaperFormat._('A10', 26, 37, PaperKind.sheet);

  static const all = [
    k40, k50, k58, k60, k70, k80, //
    a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10,
  ];

  /// Đọc `pageSize` của mẫu in. Nhận `K80`, `k80`, `A4`; cả tên khổ trong app
  /// (`size80` = K80, `size58` = K58). Không nhận ra hoặc rỗng → [k80].
  static PaperFormat parse(String? pageSize) {
    final key = (pageSize ?? '').trim().toUpperCase();
    switch (key) {
      case 'SIZE80':
        return k80;
      case 'SIZE58':
        return k58;
    }
    for (final f in all) {
      if (f.name == key) return f;
    }
    return k80;
  }

  /// Tờ rời cần in qua driver hệ điều hành, không in ESC/POS được.
  bool get needsDriver => kind == PaperKind.sheet;

  /// Bề rộng bố cục (điểm ảnh) ở [dpi] (Tool In dùng 300 DPI).
  int widthPx([int dpi = 300]) => (widthMm / 25.4 * dpi).round();

  /// Chiều cao bố cục (điểm ảnh); `null` = theo nội dung.
  int? heightPx([int dpi = 300]) {
    final h = heightMm;
    return h == null ? null : (h / 25.4 * dpi).round();
  }

  /// Khổ đầu in ESC/POS hợp với khổ này: mẫu rộng tới 60mm dùng máy 58mm, rộng
  /// hơn dùng máy 80mm. `null` với tờ rời ([needsDriver]).
  PaperSize? get headSize {
    if (needsDriver) return null;
    return widthMm <= 60 ? PaperSize.size58 : PaperSize.size80;
  }

  /// Hệ số co để phiếu bề rộng [sourcePx] vừa đầu in [head] (không phóng to).
  static double fitScale(int sourcePx, PaperSize head) {
    if (sourcePx <= 0) return 1;
    final s = head.dots / sourcePx;
    return s > 1 ? 1 : s;
  }

  @override
  String toString() => name;
}
