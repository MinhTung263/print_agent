import 'package:print_agent_core/print_agent_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mọi trạm báo hạng: hạng cao nhất thắng, bằng nhau thì mã nhỏ', () {
    expect(MqttPrintRelayTransport.winnerOf({'b': 30, 'a': 20}), 'b');
    expect(MqttPrintRelayTransport.winnerOf({'b': 30, 'a': 30}), 'a');
    expect(MqttPrintRelayTransport.winnerOf({'z': 30}), 'z');
  });

  test('có trạm bản cũ (không hạng): luật cũ, mã nhỏ nhất thắng', () {
    expect(MqttPrintRelayTransport.winnerOf({'b': 30, 'a': null}), 'a');
    expect(MqttPrintRelayTransport.winnerOf({'b': null, 'c': 30}), 'b');
  });
}
