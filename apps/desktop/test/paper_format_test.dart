import 'package:flutter_test/flutter_test.dart';

import 'package:print_agent_desktop/agent/paper_format.dart';
import 'package:print_agent_desktop/agent/paper_size.dart';

void main() {
  test('đọc pageSize của mẫu in, không nhận ra thì K80', () {
    expect(PaperFormat.parse('K58'), PaperFormat.k58);
    expect(PaperFormat.parse(' a4 '), PaperFormat.a4);
    expect(PaperFormat.parse('size58'), PaperFormat.k58);
    expect(PaperFormat.parse('size80'), PaperFormat.k80);
    expect(PaperFormat.parse(null), PaperFormat.k80);
    expect(PaperFormat.parse('Z9'), PaperFormat.k80);
  });

  test('bảng khổ đủ K40 đến K80 và A0 đến A10', () {
    expect(PaperFormat.all.length, 17);
    expect(PaperFormat.parse('K40').heightMm, 30);
    expect(PaperFormat.parse('K80').widthMm, 71);
    expect(PaperFormat.parse('A10').widthMm, 26);
  });

  test('kích thước điểm ảnh ở 300 DPI', () {
    expect(PaperFormat.a4.widthPx(), 2480);
    expect(PaperFormat.a4.heightPx(), 3508);
    expect(PaperFormat.k80.widthPx(), 839);
    expect(PaperFormat.k80.heightPx(), isNull);
  });

  test('khổ nhiệt chọn đầu in, tờ rời cần driver', () {
    expect(PaperFormat.k58.headSize, PaperSize.size58);
    expect(PaperFormat.k50.headSize, PaperSize.size58);
    expect(PaperFormat.k60.headSize, PaperSize.size58);
    expect(PaperFormat.k70.headSize, PaperSize.size80);
    expect(PaperFormat.k80.headSize, PaperSize.size80);
    expect(PaperFormat.a4.headSize, isNull);
    expect(PaperFormat.a4.needsDriver, isTrue);
    expect(PaperFormat.k80.needsDriver, isFalse);
  });

  test('co phiếu vừa đầu in, không phóng to', () {
    expect(PaperFormat.fitScale(839, PaperSize.size80), closeTo(0.686, 0.001));
    expect(PaperFormat.fitScale(300, PaperSize.size80), 1);
    expect(PaperFormat.fitScale(0, PaperSize.size80), 1);
  });
}
