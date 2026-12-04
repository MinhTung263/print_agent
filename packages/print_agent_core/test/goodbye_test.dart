import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:print_agent_core/print_agent_core.dart';

/// Kênh giả có tín hiệu "tắt chủ động".
class _ByeTransport implements PrintRelayTransport, PrintRelayGoodbye {
  final said = <String>[];
  final bye = StreamController<String>.broadcast();
  var offline = 0;

  @override
  Future<void> sayGoodbye(String agentId) async => said.add(agentId);

  @override
  Stream<String> watchGoodbyes() => bye.stream;

  @override
  Future<void> goOffline() async => offline++;

  @override
  Stream<List<Map<Object?, Object?>>> watchStations() => Stream.value([
    {'id': 'agent-1'},
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('máy theo dõi ghi nhận trạm báo tắt chủ động', () async {
    final t = _ByeTransport();
    final client = PrintRelayClient();
    await client.hasOnlineStation(t);
    t.bye.add('agent-1');
    await Future<void>.delayed(Duration.zero);
    expect(client.goodbyes.keys, ['agent-1']);
  });

  test('trạm tắt: báo tắt chủ động và gỡ trạng thái trực tuyến', () async {
    final t = _ByeTransport();
    final station = PrintRelayStation(
      transport: t,
      onJob: (_) async => true,
      stationId: 'agent-1',
    );
    await station.stop();
    expect(t.said, ['agent-1']);
    expect(t.offline, 1);
  });
}
