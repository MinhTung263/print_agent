import 'package:flutter/material.dart';
import 'package:print_agent/print_agent.dart';

import '../agent_theme.dart';
import 'glass_surface.dart';

/// Thẻ lớn ở đầu màn hình: người bán nhìn là biết trạm đang bật hay tắt và bấm
/// công tắc ngay tại đó. Dùng lời thường, không thuật ngữ.
class GlassStationHero extends StatelessWidget {
  const GlassStationHero({
    super.key,
    required this.isOn,
    required this.onChanged,
    this.notice,
  });

  final bool isOn;
  final ValueChanged<bool> onChanged;
  final String? notice;

  @override
  Widget build(BuildContext context) {
    final color = isOn ? AgentColors.success : AgentColors.muted;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.print_rounded, size: 26, color: color),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOn ? 'Trạm in đang bật' : 'Trạm in đang tắt',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AgentColors.text,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isOn
                      ? 'Máy này đang in phiếu cho các máy bán hàng trong quán. '
                            'Giữ máy mở và nối với máy in.'
                      : 'Bật để máy này in hoá đơn, phiếu bếp cho cả quán, kể cả '
                            'máy dùng mạng di động.',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: AgentColors.textSecondary,
                  ),
                ),
                if (notice != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      notice!,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.3,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          AgentSwitch(value: isOn, onChanged: onChanged),
        ],
      ),
    );
  }
}
