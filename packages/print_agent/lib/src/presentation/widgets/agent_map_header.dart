import 'dart:async';

import 'package:flutter/material.dart';
import 'package:print_agent/src/agent_domain.dart';
import 'package:print_agent/src/presentation/kit/kit.dart';

import 'agent_map_header_action.dart';

/// Tiêu đề sơ đồ + nút làm mới.
class AgentMapHeader extends StatelessWidget {
  const AgentMapHeader({
    super.key,
    required this.isAgent,
    required this.onRefresh,
    this.onArrange,
    this.offlineAgents,
    this.onClearOffline,
  });

  final bool isAgent;
  final VoidCallback onRefresh;

  /// Mở "Sắp xếp sơ đồ" (đổi thứ tự Agent / máy in).
  final VoidCallback? onArrange;

  /// Số máy Agent ngoại tuyến đang nhớ (đọc trong Obx để cập nhật khi danh sách đổi).
  final int Function()? offlineAgents;

  /// Xoá hết các máy Agent ngoại tuyến (hỏi xác nhận ở nơi gọi).
  final VoidCallback? onClearOffline;

  @override
  Widget build(BuildContext context) {
    return AppRow(
      spacing: AppSpace.sm,
      children: [
        Expanded(
          child: AppText(
            isAgent
                ? LocaleKeys.printerSetting_agentMapAgent
                : LocaleKeys.printerSetting_agentMapSender,
            variant: .title,
            maxLines: 2,
          ),
        ),
        if (onArrange != null)
          AgentMapHeaderAction(
            icon: Icons.swap_vert_rounded,
            onTap: onArrange,
            tooltip: 'Đổi thứ tự các trạm và máy in trên sơ đồ',
            label: PrintAgentUi.compactToolbar ? 'Sắp xếp' : null,
          ),
        // Máy Agent: "Thêm máy in" ngay trên sơ đồ (trước đây chỉ có trong hộp đổi tên trạm in).
        if (isAgent && PrintAgentUi.onAddPrinter != null)
          AgentMapHeaderAction(
            icon: Icons.add_rounded,
            tooltip: 'Thêm máy in cho trạm này',
            label: PrintAgentUi.compactToolbar ? 'Thêm máy in' : null,
            onTap: () => unawaited(PrintAgentUi.onAddPrinter!()),
          ),
        // Máy Agent: hiện / ẩn các trạm in khác cùng công ty (mặc định ẩn).
        if (isAgent)
          Obx(
            () => AgentMapHeaderAction(
              icon: AgentPeersVisibility.show.value
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_rounded,
              tooltip: AgentPeersVisibility.show.value
                  ? 'Đang hiện các trạm in khác — bấm để ẩn'
                  : 'Đang ẩn các trạm in khác — bấm để hiện',
              label: PrintAgentUi.compactToolbar ? 'Trạm khác' : null,
              active: AgentPeersVisibility.show.value,
              onTap: () => unawaited(
                AgentPeersVisibility.set(!AgentPeersVisibility.show.value),
              ),
            ),
          ),
        if (offlineAgents != null && onClearOffline != null)
          Obx(() {
            // Đọc danh sách đã biết để Obx dựng lại khi có máy thêm / bớt.
            KnownAgents.items.length;
            return offlineAgents!() > 0
                ? AgentMapHeaderAction(
                    icon: Icons.delete_sweep_rounded,
                    tooltip: 'Xoá các trạm đã tắt khỏi sơ đồ',
                    label: PrintAgentUi.compactToolbar ? 'Xoá trạm tắt' : null,
                    onTap: onClearOffline,
                  )
                : const SizedBox.shrink();
          }),
        Obx(
          () => AgentMapHeaderAction(
            icon: Icons.refresh_rounded,
            tooltip: 'Kiểm tra lại các máy in',
            label: PrintAgentUi.compactToolbar ? 'Làm mới' : null,
            onTap: onRefresh,
            busy: PrintAgentUi.station.watchdog.isChecking.value,
          ),
        ),
      ],
    );
  }
}
