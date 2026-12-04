import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:print_agent/src/data/agent_failover_watcher.dart';
import 'package:print_agent/src/presentation/kit/agent_ui_kit.dart';

/// Hộp hỏi "Trạm in … mất kết nối — bật máy này làm trạm in luôn không?".
/// Trả `true` khi đồng ý. Tự đóng khi lời mời hết hiệu lực ([AgentFailoverOffer.closed]).
abstract final class AgentFailoverSheet {
  static Future<bool> show(AgentFailoverOffer offer) async {
    final kit = PrintAgentUi.kit;
    var open = true;
    void autoClose() {
      if (offer.closed.value && open) Get.back<bool>(result: false);
    }

    offer.closed.addListener(autoClose);
    try {
      final result = await kit.showSheet<bool>(
        headerTitle: 'Trạm in mất kết nối',
        body: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              kit.text(
                AgentTextSpec(
                  text:
                      '"${offer.agentName}" đang tắt hoặc mất mạng nên các máy '
                      'bán hàng có thể không in được. Bật máy này làm trạm in '
                      'để việc in vẫn chạy?',
                  translate: false,
                  variant: AgentTextVariant.body,
                  tone: AgentTextTone.primary,
                  maxLines: 6,
                  useVariantMaxLines: false,
                ),
              ),
              kit.gap(8),
              kit.text(
                AgentTextSpec(
                  text: 'Máy này tới được: ${offer.printers.join(', ')}',
                  translate: false,
                  variant: AgentTextVariant.caption,
                  tone: AgentTextTone.secondary,
                  maxLines: 3,
                  useVariantMaxLines: false,
                ),
              ),
              kit.gap(16),
              kit.button(
                title: 'Bật làm trạm in',
                onPressed: () => Get.back<bool>(result: true),
              ),
              kit.gap(8),
              kit.button(
                title: 'Để sau',
                backgroundColor: const Color(0x14000000),
                titleColor: const Color(0xFF1C1C1E),
                onPressed: () => Get.back<bool>(result: false),
              ),
            ],
          ),
        ),
      );
      return result ?? false;
    } finally {
      open = false;
      offer.closed.removeListener(autoClose);
    }
  }
}
