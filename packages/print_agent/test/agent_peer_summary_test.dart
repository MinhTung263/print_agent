import 'package:flutter_test/flutter_test.dart';
import 'package:print_agent/print_agent.dart';
import 'package:print_agent/src/presentation/utils/agent_peer_cluster.dart';

Map<Object?, Object?> peer(String id, int rank, {String name = ''}) => {
  'id': id,
  'name': name,
  'rank': rank,
  'net': ['192.168.1'],
  'printers': {
    'names': [
      {'kind': 'lan', 'addr': '192.168.1.50', 'name': 'HPRT', 'ok': true},
    ],
  },
};

void main() {
  test('sơ đồ: trạm cùng khu vực xếp cạnh nhau, chưa phân ở cuối', () {
    AgentPeerEntry e(String id, String zone) => (
      info: {'id': id, if (zone.isNotEmpty) 'zone': zone},
      offlineSince: null,
    );
    final r = agentGroupByZone([
      e('1', ''),
      e('2', 'Quầy bar'),
      e('3', 'Bếp'),
      e('4', 'Bếp'),
    ]);
    expect([for (final x in r) x.info['id']], ['3', '4', '2', '1']);
    final plain = [e('1', ''), e('2', '')];
    expect(agentGroupByZone(plain), same(plain));
  });

  test('khu vực trạm khác tự khai được đọc ra (trống = chưa phân)', () {
    final r = agentPeerSummaries(
      online: [
        {...peer('b', 20), 'zone': ' Bếp '},
        peer('c', 20),
      ],
      selfId: 'a',
      selfNets: const {'192.168.1'},
      selfRank: 30,
    );
    expect(r.firstWhere((p) => p.id == 'b').zone, 'Bếp');
    expect(r.firstWhere((p) => p.id == 'c').zone, '');
  });

  const nets = {'192.168.1'};

  test('trạm máy tính hạng cao hơn máy này: là trạm chính', () {
    final r = agentPeerSummaries(
      online: [peer('b', 30, name: 'Quầy 1')],
      selfId: 'a',
      selfNets: nets,
      selfRank: 20,
    );
    expect(r.single.role, AgentPeerRole.primary);
    expect(r.single.name, 'Quầy 1');
    expect(r.single.printers.single.address, '192.168.1.50');
    expect(r.single.printers.single.ready, isTrue);
  });

  test('trạm hạng thấp hơn máy này: là dự phòng', () {
    final r = agentPeerSummaries(
      online: [peer('b', 20)],
      selfId: 'a',
      selfNets: nets,
      selfRank: 30,
    );
    expect(r.single.role, AgentPeerRole.standby);
  });

  test('cùng hạng: mã nhỏ hơn là chính', () {
    final r = agentPeerSummaries(
      online: [peer('b', 30)],
      selfId: 'a',
      selfNets: nets,
      selfRank: 30,
    );
    expect(r.single.role, AgentPeerRole.standby);
  });

  test('không liệt kê chính máy này', () {
    final r = agentPeerSummaries(
      online: [peer('a', 30), peer('b', 20)],
      selfId: 'a',
      selfNets: nets,
      selfRank: 30,
    );
    expect(r.map((e) => e.id), ['b']);
  });
}
