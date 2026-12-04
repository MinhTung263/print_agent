import 'package:flutter_test/flutter_test.dart';
import 'package:print_agent/src/domain/agent_failover.dart';
import 'package:print_agent/src/domain/agent_zone.dart';

Map<Object?, Object?> agent(
  String id, {
  List<String> net = const ['192.168.1'],
  List<Map<String, Object?>> printers = const [
    {'kind': 'lan', 'addr': '192.168.1.50', 'name': 'HPRT'},
  ],
}) => {
  'id': id,
  'name': 'Quầy $id',
  'net': net,
  'printers': {'names': printers},
};

void main() {
  final now = DateTime(2026, 12, 4, 12);
  Map<String, ({Map<Object?, Object?> info, DateTime lostAt})> lostAt(
    Map<Object?, Object?> a,
    Duration ago,
  ) => {'${a['id']}': (info: a, lostAt: now.subtract(ago))};
  const self = {'192.168.1'};

  test(
    'khu vực: trạm bếp mất, trạm quầy bar còn sống KHÔNG thay được → vẫn hỏi',
    () {
      final bep = {...agent('A'), 'zone': 'Bếp'};
      final bar = {...agent('B'), 'zone': 'Quầy bar'};
      expect(AgentFailover.hasReplacement(bep, [bar]), isFalse);
      final bep2 = {...agent('C'), 'zone': ' bếp '};
      expect(AgentFailover.hasReplacement(bep, [bar, bep2]), isTrue);
      // Chưa phân khu vực: trạm nào cùng mạng cũng thay được (như cũ).
      expect(AgentFailover.hasReplacement(agent('A'), [bar]), isTrue);
    },
  );

  test(
    'dự phòng máy in tích hợp: chọn trạm cùng khu vực, cùng khổ giấy trước',
    () {
      Map<Object?, Object?> st(
        String id,
        String zone,
        String paper,
        int rank, {
        bool ready = true,
      }) => {
        'id': id,
        'zone': zone,
        'rank': rank,
        'builtIn': {'paper': paper, 'ready': ready},
      };
      final lost = st('A', 'Bếp', 'size80', 20);
      final r = AgentZone.builtInBackup(
        lost: lost,
        online: [
          st('B', 'Quầy bar', 'size80', 30),
          st('C', 'Bếp', 'size58', 30),
          st('D', 'Bếp', 'size80', 20),
          st('E', 'Bếp', 'size80', 20, ready: false),
        ],
      );
      expect(r!['id'], 'D');
      expect(
        AgentZone.builtInBackup(
          lost: st('A', '', 'size80', 20),
          online: [st('B', '', 'size80', 20)],
        ),
        isNull,
      );
      expect(
        AgentZone.builtInBackup(
          lost: lost,
          online: [st('B', 'Quầy bar', 'size80', 20)],
        ),
        isNull,
      );
    },
  );

  test('Agent mất đủ lâu, cùng mạng, không còn trạm nào: hỏi', () {
    final a = agent('A');
    final r = AgentFailover.pick(
      lost: lostAt(a, const Duration(seconds: 30)),
      online: const [],
      selfNets: self,
      now: now,
    );
    expect(r?['id'], 'A');
  });

  test('mới mất dưới 20 giây: chưa hỏi (có thể chỉ rớt mạng chớp nhoáng)', () {
    final a = agent('A');
    expect(
      AgentFailover.pick(
        lost: lostAt(a, const Duration(seconds: 5)),
        online: const [],
        selfNets: self,
        now: now,
      ),
      isNull,
    );
  });

  test('mất quá 30 phút: thôi không hỏi', () {
    final a = agent('A');
    expect(
      AgentFailover.pick(
        lost: lostAt(a, const Duration(minutes: 31)),
        online: const [],
        selfNets: self,
        now: now,
      ),
      isNull,
    );
  });

  test('còn trạm dự phòng cùng mạng: luồng in vẫn chạy, không hỏi', () {
    final a = agent('A');
    expect(
      AgentFailover.pick(
        lost: lostAt(a, const Duration(minutes: 1)),
        online: [agent('B')],
        selfNets: self,
        now: now,
      ),
      isNull,
    );
  });

  test('trạm khác nhưng ở mạng khác: vẫn hỏi', () {
    final a = agent('A');
    expect(
      AgentFailover.pick(
        lost: lostAt(a, const Duration(minutes: 1)),
        online: [
          agent('B', net: const ['10.0.0']),
        ],
        selfNets: self,
        now: now,
      )?['id'],
      'A',
    );
  });

  test('máy này khác mạng với Agent đã mất: không hỏi', () {
    final a = agent('A');
    expect(
      AgentFailover.pick(
        lost: lostAt(a, const Duration(minutes: 1)),
        online: const [],
        selfNets: const {'172.16.0'},
        now: now,
      ),
      isNull,
    );
  });

  test(
    'Agent chỉ có máy in USB / tích hợp: máy này không tới được, không hỏi',
    () {
      final a = agent(
        'A',
        printers: const [
          {'kind': 'usb', 'name': 'USB'},
          {'kind': 'builtin', 'name': 'Tích hợp'},
        ],
      );
      expect(
        AgentFailover.pick(
          lost: lostAt(a, const Duration(minutes: 1)),
          online: const [],
          selfNets: self,
          now: now,
        ),
        isNull,
      );
    },
  );

  test('Agent bản cũ không báo mạng: không hỏi', () {
    final a = agent('A', net: const []);
    expect(
      AgentFailover.pick(
        lost: lostAt(a, const Duration(minutes: 1)),
        online: const [],
        selfNets: self,
        now: now,
      ),
      isNull,
    );
  });

  test('đã "để sau": không hỏi lại trong thời gian hoãn', () {
    final a = agent('A');
    expect(
      AgentFailover.pick(
        lost: lostAt(a, const Duration(minutes: 1)),
        online: const [],
        selfNets: self,
        now: now,
        snoozedUntil: {'A': now.add(const Duration(hours: 1))},
      ),
      isNull,
    );
  });

  test('trạm báo tắt chủ động trước khi mất: không phải lỗi, không hỏi', () {
    final a = agent('A');
    final lost = lostAt(a, const Duration(minutes: 1));
    expect(
      AgentFailover.pick(
        lost: lost,
        online: const [],
        selfNets: self,
        now: now,
        goodbyes: {'A': now.subtract(const Duration(minutes: 1, seconds: 1))},
      ),
      isNull,
    );
  });

  test('tín hiệu tắt chủ động CŨ (lần tắt trước) không che lần lỗi mới', () {
    final a = agent('A');
    expect(
      AgentFailover.pick(
        lost: lostAt(a, const Duration(minutes: 1)),
        online: const [],
        selfNets: self,
        now: now,
        goodbyes: {'A': now.subtract(const Duration(hours: 3))},
      )?['id'],
      'A',
    );
  });
}
