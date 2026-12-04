import 'package:flutter/material.dart';

/// Token của ngôn ngữ thiết kế "kính" (Liquid Glass) dùng chung cho Agent máy
/// tính trên macOS, Windows và Linux. Mọi hệ điều hành dùng CÙNG giá trị; chỉ
/// nền cửa sổ có thể khác (giai đoạn 5).
abstract final class GlassColors {
  /// Nền trang: xám xanh rất nhạt, các dải màu loang nằm trên nền này.
  static const Color page = Color(0xFFEEF2F8);

  /// Dải màu loang phía sau kính — xanh EasyPOS và tím Agent, rất nhẹ.
  static const Color blobBlue = Color(0xFF0074BD);
  static const Color blobPurple = Color(0xFF8443F7);

  /// Mặt kính: trắng trong suốt, đủ đục để chữ luôn đọc rõ.
  static const Color glassFill = Color(0xB8FFFFFF);
  static const Color glassFillStrong = Color(0xD9FFFFFF);

  /// Viền kính: sáng ở trên, mờ ở dưới (vẽ bằng gradient).
  static const Color glassEdgeTop = Color(0xCCFFFFFF);
  static const Color glassEdgeBottom = Color(0x33FFFFFF);

  /// Vạch ngăn hàng danh sách.
  static const Color hairline = Color(0x14000000);

  /// Đường kẻ mảnh giữa các hàng (nửa điểm ảnh, như macOS).
  static const Color separator = Color(0x24000000);

  static const Color shadow = Color(0x14102A43);
}

/// Bo góc đồng tâm: góc ngoài = góc trong + khoảng đệm, như iOS 26.
abstract final class GlassRadius {
  static const double control = 12;
  static const double card = 20;
  static const double sheet = 28;
  static const double pill = 999;
}

/// Độ mờ nền sau kính.
abstract final class GlassBlur {
  static const double bar = 24;
  static const double panel = 18;
}
