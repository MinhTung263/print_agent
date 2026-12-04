import 'dart:ui';

import 'package:flutter/material.dart';

import 'glass_tokens.dart';

/// Mặt kính: làm mờ phần nằm sau, phủ màu trắng trong suốt, viền sáng mảnh.
///
/// Chỉ dùng cho thanh nổi và vài bảng (làm mờ liên tục tốn GPU). Thẻ nội dung
/// thông thường dùng [GlassCard] (không làm mờ).
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = GlassRadius.card,
    this.blur = GlassBlur.panel,
    this.fill = GlassColors.glassFill,
    this.padding = EdgeInsets.zero,
    this.shadow = true,
  });

  final Widget child;
  final double radius;
  final double blur;
  final Color fill;
  final EdgeInsetsGeometry padding;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: shadow
            ? const [
                BoxShadow(
                  color: GlassColors.shadow,
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: CustomPaint(
            foregroundPainter: _GlassEdgePainter(radius),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(color: fill),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Viền sáng mảnh: đậm ở cạnh trên, nhạt dần xuống dưới.
class _GlassEdgePainter extends CustomPainter {
  const _GlassEdgePainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.5);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [GlassColors.glassEdgeTop, GlassColors.glassEdgeBottom],
      ).createShader(rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)),
      paint,
    );
  }

  @override
  bool shouldRepaint(_GlassEdgePainter old) => old.radius != radius;
}

/// Thẻ nội dung: trắng đặc, bo 20, bóng rất nhẹ, không viền (kiểu nhóm của
/// Cài đặt trên iOS). Không làm mờ nên rẻ khi có nhiều thẻ.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = GlassRadius.card,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0F102A43),
          blurRadius: 16,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
}

/// Nền trang: màu nhạt kèm hai dải màu loang (xanh, tím) cho kính có cái để mờ.
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: GlassColors.page,
    child: Stack(
      fit: StackFit.expand,
      children: [
        const Positioned(
          left: -160,
          top: -180,
          child: _Blob(color: GlassColors.blobBlue, size: 520, alpha: 0.16),
        ),
        const Positioned(
          right: -200,
          bottom: -220,
          child: _Blob(color: GlassColors.blobPurple, size: 600, alpha: 0.14),
        ),
        child,
      ],
    ),
  );
}

class _Blob extends StatelessWidget {
  const _Blob({required this.color, required this.size, required this.alpha});

  final Color color;
  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
        ),
      ),
    ),
  );
}

/// Đường kẻ giữa các hàng kiểu macOS: mảnh (nửa điểm), [indent] thụt vào cho thẳng
/// với chữ (bỏ qua biểu tượng bên trái), không chạm mép phải.
class GlassDivider extends StatelessWidget {
  const GlassDivider({super.key, this.indent = 0, this.endIndent = 0});

  final double indent;
  final double endIndent;

  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    thickness: 0.5,
    indent: indent,
    endIndent: endIndent,
    color: GlassColors.separator,
  );
}
