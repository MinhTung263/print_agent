import 'dart:async';

import 'package:flutter/material.dart';
import 'package:print_agent/print_agent.dart' show AgentSwitch;

import '../../update/agent_updater.dart';
import '../agent_theme.dart';
import '../glass/glass_list.dart';

/// Phiên bản Agent + tự cập nhật: tải bản mới ngầm, cài khi máy rảnh; khách có thể bấm "Cập nhật ngay".
/// Bản chạy từ mã nguồn (không có phiên bản) không hiện gì.
class UpdateCard extends StatelessWidget {
  const UpdateCard({super.key, required this.updater});

  final AgentUpdater updater;

  @override
  Widget build(BuildContext context) {
    if (!updater.enabled) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: updater,
      builder: (context, _) {
        final u = updater;
        final stage = u.stage;
        final next = u.available?.version;
        final (title, caption) = switch (stage) {
          UpdateStage.downloading => (
            'Đang tải bản $next',
            '${(u.progress * 100).round()}%',
          ),
          UpdateStage.manual => (
            'Có bản mới $next',
            'Bấm "Tải về", mở tệp .dmg rồi kéo Agent vào thư mục Applications (thay bản cũ).',
          ),
          UpdateStage.ready => (
            'Có bản mới $next',
            u.autoInstall
                ? 'Agent sẽ tự cập nhật khi máy không in trong ít phút. Hoặc bấm "Cập nhật ngay".'
                : 'Bấm "Cập nhật ngay" để cài.',
          ),
          UpdateStage.installing => (
            'Đang cài bản $next',
            'Agent sẽ tự mở lại sau vài giây.',
          ),
          UpdateStage.checking => ('Đang kiểm tra bản mới…', ''),
          UpdateStage.error => ('Chưa cập nhật được', u.error ?? ''),
          UpdateStage.idle => (
            'Phiên bản ${u.current}',
            u.upToDate ? 'Đã là bản mới nhất.' : '',
          ),
        };
        final busy =
            stage == UpdateStage.downloading ||
            stage == UpdateStage.installing ||
            stage == UpdateStage.checking;
        final Widget? action = switch (stage) {
          UpdateStage.manual => _pill(
            'Tải về',
            () => unawaited(u.openDownload()),
          ),
          UpdateStage.ready => _pill(
            'Cập nhật ngay',
            () => unawaited(u.install()),
          ),
          UpdateStage.error => _pill(
            'Thử lại',
            () => unawaited(u.check(manual: true)),
          ),
          UpdateStage.idle => _pill(
            'Kiểm tra',
            () => unawaited(u.check(manual: true)),
          ),
          _ =>
            busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
        };
        final hasNew =
            stage == UpdateStage.ready || stage == UpdateStage.manual;
        return GlassGroup(
          title: 'PHIÊN BẢN',
          children: [
            GlassRow(
              icon: hasNew
                  ? Icons.arrow_circle_down_rounded
                  : Icons.check_circle_rounded,
              iconColor: hasNew ? AgentColors.primary : const Color(0xFF34C759),
              title: title,
              subtitle: caption.isEmpty ? null : caption,
              trailing: action,
            ),
            if (stage == UpdateStage.downloading)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: LinearProgressIndicator(
                  value: u.progress == 0 ? null : u.progress,
                ),
              ),
            if (!u.manualOnly)
              GlassRow(
                icon: Icons.sync_rounded,
                iconColor: const Color(0xFF8E8E93),
                title: 'Tự cập nhật khi máy rảnh',
                trailing: AgentSwitch(
                  value: u.autoInstall,
                  onChanged: u.setAutoInstall,
                ),
              ),
          ],
        );
      },
    );
  }

  static Widget _pill(String label, VoidCallback onTap) => FilledButton(
    onPressed: onTap,
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 36),
      padding: const EdgeInsets.symmetric(horizontal: 16),
    ),
    child: Text(label),
  );
}
