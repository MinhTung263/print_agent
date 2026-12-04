import 'dart:async';

import 'package:flutter/material.dart';
import 'package:print_agent/src/data/agent_zone_routes.dart';
import 'package:print_agent/src/data/known_agents.dart';
import 'package:print_agent/src/domain/agent_zone.dart';
import 'package:print_agent/src/domain/entities/agent_print_route.dart';
import 'package:print_agent/src/domain/ports/agent_host.dart';
import 'package:print_agent/src/domain/ports/agent_print_routing_store.dart';
import 'package:print_agent/src/presentation/kit/kit.dart';

/// Thẻ "In theo chức năng": tóm tắt chức năng → máy in, hai công tắc chung của cửa hàng và nút
/// mở bảng cấu hình. Cấu hình THEO TÀI KHOẢN (dùng chung mọi máy), Agent chỉ là nơi sửa.
/// Không có kho ([PrintAgentUi.printRouting] rỗng) thì không hiện.
class AgentPrintRoutingCard extends StatefulWidget {
  const AgentPrintRoutingCard({super.key, required this.store});

  final AgentPrintRoutingStore store;

  @override
  State<AgentPrintRoutingCard> createState() => _AgentPrintRoutingCardState();
}

class _AgentPrintRoutingCardState extends State<AgentPrintRoutingCard> {
  List<AgentPrintRoute> _routes = const [];
  bool _preview = true;
  bool _askCopies = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final routes = await widget.store.load();
      final preview = await widget.store.previewBeforePayment();
      final ask = await widget.store.askCopiesEachPrint();
      if (!mounted) return;
      setState(() {
        _routes = routes;
        _preview = preview;
        _askCopies = ask;
        _loaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  Future<void> _setPreview(bool v) async {
    setState(() => _preview = v);
    await _persist(() => widget.store.setPreviewBeforePayment(v), () {
      if (mounted) setState(() => _preview = !v);
    });
  }

  Future<void> _setAskCopies(bool v) async {
    setState(() => _askCopies = v);
    await _persist(() => widget.store.setAskCopiesEachPrint(v), () {
      if (mounted) setState(() => _askCopies = !v);
    });
  }

  /// Lưu không được: trả công tắc về như cũ và báo — không để khách tưởng đã lưu.
  Future<void> _persist(
    Future<void> Function() save,
    VoidCallback rollback,
  ) async {
    try {
      await save();
    } catch (_) {
      rollback();
      unawaited(
        PrintAgentUi.kit.notify(
          message: LocaleKeys.printerSetting_routingSaveFailed.tr,
          type: AgentNoticeLevel.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BaseCard.section(
      child: AppColumn(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.sm,
        children: [
          const AppText(
            LocaleKeys.printerSetting_routingTitle,
            variant: .title,
          ),
          const AppText(
            LocaleKeys.printerSetting_routingCardHint,
            variant: .caption,
            tone: .secondary,
            maxLines: 2,
          ),
          if (!_loaded)
            PrintAgentUi.kit.spinner()
          else ...[
            _FunctionTable(routes: _routes),
            BaseCupertinoSwitch(
              value: _preview,
              onChanged: (v) => unawaited(_setPreview(v)),
              leftLabel: LocaleKeys.printerSetting_routingPreview,
              mainAxisSize: MainAxisSize.max,
            ),
            BaseCupertinoSwitch(
              value: _askCopies,
              onChanged: (v) => unawaited(_setAskCopies(v)),
              leftLabel: LocaleKeys.printerSetting_routingAskCopies,
              mainAxisSize: MainAxisSize.max,
            ),
            const _ZoneRoutes(),
            const AppText(
              LocaleKeys.printerSetting_routingHowTo,
              variant: .caption,
              tone: .secondary,
              maxLines: 2,
            ),
          ],
        ],
      ),
    );
  }
}

/// "Chức năng → các máy in đang nhận", GOM theo danh sách máy: các chức năng đang in ra cùng một bộ máy
/// nằm chung một khối (tên chức năng ở trên, máy in dạng nhãn ở dưới) nên không lặp lại cùng một dãy
/// tên máy ở mọi dòng. Khối "Chưa có máy" luôn ở cuối, màu nhạt, để khách thấy ngay chỗ còn thiếu.
class _FunctionTable extends StatelessWidget {
  const _FunctionTable({required this.routes});

  final List<AgentPrintRoute> routes;

  List<String> _printersOf(AgentPrintFunction f) {
    final names = <String>[];
    for (final r in routes) {
      final n = (r.printerName ?? '').trim();
      if (r.function == f && n.isNotEmpty && !names.contains(n)) names.add(n);
    }
    return names;
  }

  /// Nhóm chức năng theo bộ máy in (giữ thứ tự xuất hiện; nhóm không máy xếp cuối).
  List<(List<AgentPrintFunction>, List<String>)> _groups() {
    final byKey = <String, (List<AgentPrintFunction>, List<String>)>{};
    for (final f in AgentPrintFunction.values) {
      final names = _printersOf(f);
      final key = ([...names]..sort()).join('\u0000');
      byKey.putIfAbsent(key, () => ([], names)).$1.add(f);
    }
    final all = byKey.values.toList();
    return [
      ...all.where((g) => g.$2.isNotEmpty),
      ...all.where((g) => g.$2.isEmpty),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groups();
    return AppColumn(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        for (final g in groups)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(
                alpha: g.$2.isEmpty ? 0.02 : 0.035,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: AppColumn(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.xs,
              children: [
                AppText.raw(
                  g.$1.map((f) => f.title).join(' · '),
                  variant: .body,
                  maxLines: 4,
                ),
                if (g.$2.isEmpty)
                  const AppText(
                    LocaleKeys.printerSetting_routingNone,
                    variant: .caption,
                    tone: .tertiary,
                  )
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for (final n in g.$2) _PrinterChip(n)],
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PrinterChip extends StatelessWidget {
  const _PrinterChip(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: Colors.black.withValues(alpha: 0.1)),
    ),
    child: AppText.raw(name, variant: .caption, maxLines: 1),
  );
}

/// "Khu vực nhận phiếu": mỗi chức năng chọn một khu vực (hoặc không). Khu vực lấy từ
/// các trạm đã đặt khu vực (kể cả trạm đã tắt gần đây) và máy này. Chưa có khu vực
/// nào thì chỉ hiện hướng dẫn đặt khu vực cho trạm.
class _ZoneRoutes extends StatelessWidget {
  const _ZoneRoutes();

  static const _none = '\u0000none';

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      AgentZoneRoutes.ensureLoaded();
      final assigned = AgentZoneRoutes.routes;
      final zones = <String>{
        for (final k in KnownAgents.items)
          if (AgentZone.of(k.info).isNotEmpty) AgentZone.of(k.info),
        if (PrintAgentUi.station.zone.trim().isNotEmpty)
          PrintAgentUi.station.zone.trim(),
        ...assigned.values,
      }.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      return AppColumn(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xs,
        children: [
          const AppText(
            LocaleKeys.printerSetting_zoneRoutesTitle,
            variant: .title,
          ),
          AppText(
            zones.isEmpty
                ? LocaleKeys.printerSetting_zoneRoutesNoZone
                : LocaleKeys.printerSetting_zoneRoutesHint,
            variant: .caption,
            tone: .secondary,
            maxLines: 4,
          ),
          if (zones.isNotEmpty)
            for (final f in AgentPrintFunction.values)
              // Tem nhãn in ra máy in tem của máy đang bán, không đi theo khu vực.
              if (f != AgentPrintFunction.label)
                Row(
                  children: [
                    Expanded(
                      child: AppText.raw(f.title, variant: .body, maxLines: 1),
                    ),
                    PopupMenuButton<String>(
                      tooltip: f.title,
                      onSelected: (z) => unawaited(
                        AgentZoneRoutes.set(f.value, z == _none ? null : z),
                      ),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: _none,
                          child: AppText(
                            LocaleKeys.printerSetting_zoneRoutesAny,
                            variant: .body,
                          ),
                        ),
                        for (final z in zones)
                          PopupMenuItem(
                            value: z,
                            child: AppText.raw(z, variant: .body),
                          ),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            assigned[f.value] == null
                                ? const AppText(
                                    LocaleKeys.printerSetting_zoneRoutesAny,
                                    variant: .caption,
                                    tone: .tertiary,
                                  )
                                : AppText.raw(
                                    assigned[f.value]!,
                                    variant: .body,
                                    textColor: AppColors.primaryBlueBase,
                                  ),
                            const Icon(Icons.expand_more_rounded, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        ],
      );
    });
  }
}
