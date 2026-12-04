import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:print_agent/print_agent.dart';

import 'support/fake_host.dart';
import 'support/fake_station.dart';

AgentJobLog _log(String printer, {bool ok = true}) => AgentJobLog(
  at: DateTime.now(),
  isLabel: false,
  printerName: printer,
  ok: ok,
  viaLan: true,
  durationMs: 100,
);

void main() {
  setUp(() {
    PrintAgentModule.init(FakeHost());
    PrintAgentUi.init(const MaterialAgentUiKit(), station: FakeStation());
    Get.locale = const Locale('vi', 'VN');
    AgentJobLogStore.logs.clear();
  });

  Widget host() =>
      GetMaterialApp(home: const Scaffold(body: AgentJobLogSheet()));

  testWidgets('chọn vài phiếu rồi xoá: chỉ các phiếu đó biến mất', (t) async {
    AgentJobLogStore.add(_log('A'));
    AgentJobLogStore.add(_log('B'));
    AgentJobLogStore.add(_log('C'));
    await t.pumpWidget(host());
    await t.tap(find.byKey(const ValueKey('job_select_toggle')));
    await t.pump();
    // Chưa chọn gì: nút xoá tắt.
    expect(
      t
          .widget<FilledButton>(find.byKey(const ValueKey('job_delete')))
          .onPressed,
      isNull,
    );
    await t.tap(find.byKey(const ValueKey('job_pick_0'))); // C (mới nhất)
    await t.tap(find.byKey(const ValueKey('job_pick_2'))); // A
    await t.pump();
    await t.tap(find.byKey(const ValueKey('job_delete')));
    await t.pump();
    expect(AgentJobLogStore.logs.map((l) => l.printerName), ['B']);
    // Xoá xong thoát chế độ chọn.
    expect(find.byKey(const ValueKey('job_delete')), findsNothing);
    await t.pump(const Duration(seconds: 4)); // hết hẹn giờ lưu
  });

  testWidgets('chọn tất cả rồi xoá: nhật ký trống', (t) async {
    AgentJobLogStore.add(_log('A'));
    AgentJobLogStore.add(_log('B', ok: false));
    await t.pumpWidget(host());
    await t.tap(find.byKey(const ValueKey('job_select_toggle')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('job_select_all')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('job_delete')));
    await t.pump();
    expect(AgentJobLogStore.logs, isEmpty);
    await t.pump(const Duration(seconds: 4));
  });
}
