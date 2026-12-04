import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:print_agent_core/print_agent_core.dart';

import '../domain/agent_failover.dart';
import '../domain/agent_zone.dart';
import '../domain/agent_primary.dart';
import '../presentation/ports/agent_station.dart';
import '../print_agent_module.dart';

/// Lời mời "bật làm Agent luôn không" cho máy này.
class AgentFailoverOffer {
  AgentFailoverOffer({
    required this.agentId,
    required this.agentName,
    required this.printers,
    this.zone = '',
  });

  /// Khu vực của Agent đã mất; máy bật thay sẽ nhận khu vực này (nếu chưa có).
  final String zone;

  final String agentId;
  final String agentName;

  /// Tên các máy in mạng của Agent đã mất mà máy này tới được.
  final List<String> printers;

  /// Bật `true` khi lời mời hết hiệu lực (đã có Agent khác lên thay) — giao diện
  /// nên đóng hộp hỏi.
  final ValueNotifier<bool> closed = ValueNotifier(false);
}

/// Theo dõi Agent trong mạng: Agent đang trực tuyến bỗng mất mà không còn trạm nào
/// khác cùng mạng thì máy này (đang mở app, chưa làm Agent, tới được máy in của
/// Agent đó) hỏi người dùng có bật làm Agent không — luồng in khỏi đứt.
///
/// Mọi máy đủ điều kiện cùng được hỏi; máy nào bật trước thì lời mời ở các máy còn
/// lại tự đóng (đã có Agent trong mạng). Chỉ tính Agent mất khi đang theo dõi —
/// mở app lúc Agent đã tắt từ trước thì không hỏi.
class AgentFailoverWatcher {
  AgentFailoverWatcher({
    required this.station,
    required this.onOffer,
    this.checkEvery = const Duration(seconds: 15),
    bool Function()? isForeground,
    Future<bool> Function(String address)? probe,
    DateTime Function()? now,
    Future<Set<String>> Function()? selfNets,
  }) : _isForeground = isForeground ?? _defaultForeground,
       _probe = probe ?? _defaultProbe,
       _now = now ?? DateTime.now,
       _selfNets = selfNets ?? _defaultNets;

  final AgentStation station;

  /// Hiện lời mời; trả `true` khi người dùng đồng ý bật làm Agent.
  final Future<bool> Function(AgentFailoverOffer offer) onOffer;
  final Duration checkEvery;
  final bool Function() _isForeground;
  final Future<bool> Function(String address) _probe;
  final DateTime Function() _now;
  final Future<Set<String>> Function() _selfNets;

  Timer? _timer;
  bool _busy = false;
  bool _seen = false;
  Map<String, Map<Object?, Object?>> _prev = {};
  final Map<String, ({Map<Object?, Object?> info, DateTime lostAt})> _lost = {};
  final Map<String, DateTime> _snoozed = {};
  AgentFailoverOffer? _open;

  static bool _defaultForeground() {
    final s = WidgetsBinding.instance.lifecycleState;
    return s == null || s == AppLifecycleState.resumed;
  }

  static Future<bool> _defaultProbe(String address) async {
    try {
      final s = await Socket.connect(
        address,
        9100,
        timeout: const Duration(milliseconds: 1500),
      );
      s.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<Set<String>> _defaultNets() async =>
      AgentPrimary.netsOf(await PrintRelayLanServer.localIpv4s());

  void start() {
    _timer ??= Timer.periodic(checkEvery, (_) => unawaited(tick()));
    station.relay.stations.addListener(_onStations);
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    station.relay.stations.removeListener(_onStations);
    _close();
  }

  void _onStations() => unawaited(tick());

  /// Một lượt kiểm tra (gọi định kỳ và khi danh sách trạm đổi).
  Future<void> tick() async {
    if (_busy) return;
    _busy = true;
    try {
      if (station.relay.isStation.value || station.boundElsewhere) {
        _close();
        _prev = {};
        _lost.clear();
        _seen = false;
        return;
      }
      final List<Map<Object?, Object?>> online;
      try {
        online = await station.relay.onlineStations();
      } catch (_) {
        return;
      }
      _track(online);
      await _decide(online);
    } finally {
      _busy = false;
    }
  }

  void _track(List<Map<Object?, Object?>> online) {
    final now = _now();
    final ids = {
      for (final a in online)
        if (a['id'] != null) '${a['id']}',
    };
    // Lần đầu chỉ ghi nhận — không coi Agent chưa từng thấy là "vừa mất".
    if (_seen) {
      for (final e in _prev.entries) {
        if (!ids.contains(e.key)) {
          _lost.putIfAbsent(e.key, () => (info: e.value, lostAt: now));
        }
      }
    }
    _lost.removeWhere((id, _) => ids.contains(id));
    _prev = {
      for (final a in online)
        if (a['id'] != null) '${a['id']}': a,
    };
    _seen = true;
  }

  Future<void> _decide(List<Map<Object?, Object?>> online) async {
    final open = _open;
    if (open != null) {
      // Đã có Agent khác lên thay (hoặc Agent cũ về lại): lời mời hết hiệu lực.
      final lost = _lost[open.agentId];
      if (lost == null || AgentFailover.hasReplacement(lost.info, online)) {
        _close();
      }
      return;
    }
    if (!_isForeground()) return;
    final lost = AgentFailover.pick(
      lost: _lost,
      online: online,
      selfNets: await _selfNets(),
      now: _now(),
      snoozedUntil: _snoozed,
      goodbyes: station.relay.recentGoodbyes,
    );
    if (lost == null) return;
    // Tới được ít nhất một máy in mạng của Agent đã mất thì mới đáng hỏi.
    final reachable = <String>[];
    for (final p in AgentFailover.lanPrinters(lost)) {
      if (await _probe(p.address)) {
        reachable.add(p.name.isEmpty ? p.address : p.name);
      }
    }
    if (reachable.isEmpty) return;
    final id = '${lost['id']}';
    final offer = AgentFailoverOffer(
      agentId: id,
      agentName: AgentFailover.nameOf(lost),
      printers: reachable,
      zone: AgentZone.of(lost),
    );
    _open = offer;
    PrintAgentModule.host.log(
      '[AGENT] Agent "${offer.agentName}" mất kết nối — hỏi bật máy này làm Agent',
    );
    unawaited(_ask(offer));
  }

  Future<void> _ask(AgentFailoverOffer offer) async {
    var accepted = false;
    try {
      accepted = await onOffer(offer);
    } catch (e) {
      PrintAgentModule.host.log('[AGENT] Hỏi bật Agent lỗi: $e');
    }
    if (!identical(_open, offer)) return;
    _open = null;
    if (accepted && !offer.closed.value) {
      // Thay trạm của một khu vực: máy này vào khu vực đó để các máy khác thấy
      // "Bếp" vẫn còn trạm (và lệnh in bếp tiếp tục đi qua đây).
      if (offer.zone.isNotEmpty && station.zone.trim().isEmpty) {
        await station.setZone(offer.zone);
      }
      await station.setEnabled(true);
    } else if (!accepted && !offer.closed.value) {
      _snoozed[offer.agentId] = _now().add(AgentFailover.snooze);
    }
  }

  void _close() {
    final open = _open;
    if (open == null) return;
    open.closed.value = true;
    _open = null;
  }
}
