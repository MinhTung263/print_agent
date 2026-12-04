import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:print_agent/print_agent.dart';

import 'support/fake_host.dart';
import 'support/fake_station.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    PrintAgentModule.init(FakeHost());
    PrintAgentUi.init(
      const MaterialAgentUiKit(tablet: false),
      station: FakeStation(),
    );
  });

  testWidgets(
    'điện thoại: thanh công tắc chuyển mục, mỗi lần chỉ thấy một mục',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AgentLayout(
              top: const SizedBox(),
              map: const SizedBox(),
              side: const [],
              phoneTabs: const [
                AgentLayoutTab(
                  label: 'Máy in',
                  icon: Icons.print_rounded,
                  children: [Text('noi dung 1')],
                ),
                AgentLayoutTab(
                  label: 'Lệnh in',
                  icon: Icons.receipt_long_rounded,
                  children: [Text('noi dung 2')],
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('noi dung 1'), findsOneWidget);
      expect(find.text('noi dung 2'), findsNothing);
      await t.tap(find.text('Lệnh in'));
      await t.pump();
      expect(find.text('noi dung 2'), findsOneWidget);
      expect(find.text('noi dung 1'), findsNothing);
    },
  );
}
