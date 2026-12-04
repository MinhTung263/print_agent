import 'package:flutter_test/flutter_test.dart';
import 'package:print_agent/print_agent.dart';

import 'support/fake_host.dart';

Map<Object?, Object?> st(
  String id,
  String zone, {
  int rank = 20,
  bool ready = true,
}) => {
  'id': id,
  'zone': zone,
  'rank': rank,
  'builtIn': {'paper': 'size80', 'ready': ready},
};

void main() {
  setUp(() => PrintAgentModule.init(FakeHost(companyKey: 'zone-test')));

  test('gán khu vực cho chức năng: lưu, đọc lại, bỏ', () async {
    expect(AgentZoneRoutes.zoneOf(2), isNull);
    await AgentZoneRoutes.set(2, 'Bếp');
    expect(AgentZoneRoutes.zoneOf(2), 'Bếp');
    await AgentZoneRoutes.set(2, '  ');
    expect(AgentZoneRoutes.zoneOf(2), isNull);
  });

  test(
    'chọn MỘT trạm của khu vực: chỉ trạm bật dùng, trực tuyến, sẵn sàng',
    () async {
      await AgentZoneRoutes.set(2, 'Bếp');
      final online = [
        st('B', 'Bếp', rank: 30),
        st('C', 'Bếp', rank: 20),
        st('D', 'Quầy bar', rank: 30),
        st('E', 'Bếp', rank: 40, ready: false),
      ];
      // Trạm B hạng cao nhất trong khu vực (E chưa sẵn sàng, D khác khu vực).
      expect(
        AgentZoneRoutes.stationFor(
          2,
          online: online,
          allowed: {'B', 'C', 'D', 'E'},
        ),
        'B',
      );
      // B chưa bật dùng → sang C.
      expect(
        AgentZoneRoutes.stationFor(2, online: online, allowed: {'C', 'D'}),
        'C',
      );
      // Không trạm nào dùng được → null (nơi gọi in như cũ).
      expect(
        AgentZoneRoutes.stationFor(2, online: online, allowed: {'D'}),
        isNull,
      );
      // Chức năng không gán khu vực → null.
      expect(
        AgentZoneRoutes.stationFor(3, online: online, allowed: {'B'}),
        isNull,
      );
      await AgentZoneRoutes.set(2, null);
    },
  );
}
