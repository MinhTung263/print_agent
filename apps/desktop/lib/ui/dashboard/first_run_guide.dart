import 'dart:async';

import 'package:flutter/material.dart';

import '../../agent/agent_store.dart';
import '../../agent/desktop_agent.dart';
import '../agent_theme.dart';
import '../glass/glass_surface.dart';
import 'add_printer_action.dart';

/// Hướng dẫn lần đầu cho người bán: 3 bước chọn máy in, in thử, bật trạm. Tự ẩn
/// khi xong cả 3 bước hoặc khi bấm "Ẩn hướng dẫn".
class FirstRunGuide extends StatefulWidget {
  const FirstRunGuide({super.key, required this.agent});

  final DesktopAgent agent;

  static const _dismissKey = 'guideDismissed';
  static const _testedKey = 'guideTested';

  @override
  State<FirstRunGuide> createState() => _FirstRunGuideState();
}

class _FirstRunGuideState extends State<FirstRunGuide> {
  bool _dismissed = AgentStore.get(FirstRunGuide._dismissKey) == '1';
  bool _tested = AgentStore.get(FirstRunGuide._testedKey) == '1';

  void _dismiss() {
    AgentStore.set(FirstRunGuide._dismissKey, '1');
    setState(() => _dismissed = true);
  }

  Future<void> _testPrint() async {
    final agent = widget.agent;
    final address = agent.config.printer;
    if (address.isEmpty) return;
    final error = await agent.printTestTo(address);
    if (!mounted) return;
    if (error == null) {
      AgentStore.set(FirstRunGuide._testedKey, '1');
      setState(() => _tested = true);
      return;
    }
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(backgroundColor: AgentColors.error, content: Text(error)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: widget.agent,
      builder: (context, _) {
        final agent = widget.agent;
        final hasPrinter = agent.config.hasPrinter;
        final on = agent.isOn;
        if (hasPrinter && _tested && on) return const SizedBox.shrink();
        return GlassCard(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Bắt đầu in trong 3 bước',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AgentColors.text,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _dismiss,
                    child: const Text('Ẩn hướng dẫn'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              _Step(
                number: 1,
                done: hasPrinter,
                title: 'Chọn máy in',
                hint: 'Bật máy in, nối cùng mạng hoặc cắm USB vào máy này.',
                action: hasPrinter ? null : 'Chọn máy in',
                onAction: () => unawaited(desktopAddPrinter(agent)),
              ),
              _Step(
                number: 2,
                done: _tested,
                enabled: hasPrinter,
                title: 'In thử một phiếu',
                hint: 'Kiểm tra máy in ra giấy đúng.',
                action: hasPrinter && !_tested ? 'In thử' : null,
                onAction: () => unawaited(_testPrint()),
              ),
              _Step(
                number: 3,
                done: on,
                enabled: hasPrinter,
                title: 'Bật trạm in',
                hint: 'Gạt công tắc ở trên để máy bán hàng gửi phiếu sang.',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.done,
    required this.title,
    required this.hint,
    this.enabled = true,
    this.action,
    this.onAction,
  });

  final int number;
  final bool done;
  final bool enabled;
  final String title;
  final String hint;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final color = done
        ? AgentColors.success
        : (enabled ? AgentColors.primary : AgentColors.muted);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: done
                ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                : Text(
                    '$number',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: enabled ? AgentColors.text : AgentColors.muted,
                  ),
                ),
                Text(
                  hint,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AgentColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (action != null && enabled)
            FilledButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}
