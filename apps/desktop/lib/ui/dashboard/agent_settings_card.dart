import 'dart:async';

import 'package:flutter/material.dart';
import 'package:print_agent/print_agent.dart' show AgentSwitch;

import '../../desktop/autostart.dart';
import '../glass/glass_list.dart';

/// Cài đặt chung của trạm in: tự chạy khi bật máy. Cài đặt từng máy in nằm trong
/// chi tiết máy in trên sơ đồ.
class AgentSettingsCard extends StatelessWidget {
  const AgentSettingsCard({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Autostart.supported) return const SizedBox.shrink();
    return GlassGroup(
      title: 'CHUNG',
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: Autostart.instance.enabled,
          builder: (_, on, _) => GlassRow(
            icon: Icons.power_settings_new_rounded,
            iconColor: const Color(0xFF34C759),
            title: 'Tự chạy khi bật máy',
            subtitle: 'Chạy ẩn dưới khay hệ thống để luôn nhận lệnh in',
            trailing: AgentSwitch(
              value: on,
              onChanged: (v) => unawaited(Autostart.instance.set(v)),
            ),
          ),
        ),
      ],
    );
  }
}
