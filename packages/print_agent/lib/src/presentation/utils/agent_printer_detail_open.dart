import 'package:flutter/widgets.dart';
import 'package:print_agent/src/agent_domain.dart';
import 'package:print_agent/src/presentation/widgets/agent_printers_map.dart';
import 'package:print_agent/src/presentation/widgets/sheets/agent_printer_detail_sheet.dart';

/// Mở bảng chi tiết một máy in của máy này (như bấm máy in trên sơ đồ): thông tin,
/// công tắc nhận lệnh, kết nối lại. Dành cho app chủ tự dựng danh sách máy in.
VoidCallback agentPrinterDetailOpener(
  AgentPrinterStatus<AgentPrinterRef> status,
) => agentShowPrinterDetail(
  AgentPrintersMap.detailOf(status, AgentPrinterSwitches.off.toSet()),
);
