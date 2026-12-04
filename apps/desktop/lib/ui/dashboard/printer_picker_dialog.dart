import '../glass/glass_surface.dart';
import '../glass/glass_tokens.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart' show Obx;
import 'package:print_agent/print_agent.dart'
    show AgentNoticeLevel, PrintAgentModule;
import '../widgets/agent_spinner.dart';

import '../agent_theme.dart';
import 'printer_picker/manual_ip_field.dart';
import 'printer_picker/printer_picker_parts.dart';
import '../../printers/data/desktop_printer_discovery.dart';
import '../../agent/printer_type.dart';
import '../../printers/printer_beep_plan.dart';
import '../../printers/printer_discovery.dart';
import '../../printers/printer_option.dart';
import '../../printers/printer_picker_list.dart';
import 'printer_picker/printer_option_tile.dart';

/// Chọn máy in của trạm in: tự dò CÙNG LÚC máy in mạng (cổng 9100) và máy in
/// cắm USB, hiện chung một danh sách thẻ — bấm chọn rồi "Dùng máy in này".
/// Chỉ có một máy in thì chọn sẵn. Không thấy thì nhập IP (kiểm tra kết nối
/// trước khi thêm).
///
/// Trả địa chỉ (`ip` / `ip:cổng` / địa chỉ USB), chuỗi rỗng khi bỏ chọn,
/// `null` khi đóng.
Future<String?> showPrinterPickerDialog(
  BuildContext context, {
  String current = '',
  PrinterDiscovery discovery = const DesktopPrinterDiscovery(),
}) => showDialog<String>(
  context: context,
  builder: (_) => _PrinterPickerDialog(current: current, discovery: discovery),
);

/// Chọn NHIỀU máy in một lúc (thêm nhanh vào trạm in): tick các máy muốn thêm rồi bấm
/// "Thêm N máy in". Máy [current] (đang dùng) hiện nhưng không chọn lại được. Trả danh
/// sách địa chỉ (đã cài đặt xong với máy USB chưa cài), `null` khi đóng.
Future<List<String>?> showPrintersPickerDialog(
  BuildContext context, {
  String current = '',
  Set<String> added = const {},
  Set<String> addedMacs = const {},
  bool Function(String address)? connectedOf,
  PrinterDiscovery discovery = const DesktopPrinterDiscovery(),
}) => showDialog<List<String>>(
  context: context,
  builder: (_) => _PrinterPickerDialog(
    current: current,
    added: added,
    addedMacs: addedMacs,
    connectedOf: connectedOf,
    discovery: discovery,
    multi: true,
  ),
);

class _PrinterPickerDialog extends StatefulWidget {
  const _PrinterPickerDialog({
    required this.current,
    this.added = const {},
    this.addedMacs = const {},
    this.connectedOf,
    required this.discovery,
    this.multi = false,
  });

  final bool multi;
  final String current;

  /// Địa chỉ các máy đã thêm vào trạm (ngoài máy in chính): hiện "Đã thêm", không chọn lại.
  final Set<String> added;

  /// MAC các máy đã thêm: máy dò thấy cùng MAC là máy đã thêm (dù IP đã đổi).
  final Set<String> addedMacs;

  /// Máy [address] đang kết nối không (trạng thái sống của trạm in) — hiện cạnh máy đã thêm.
  final bool Function(String address)? connectedOf;
  final PrinterDiscovery discovery;

  @override
  State<_PrinterPickerDialog> createState() => _PrinterPickerDialogState();
}

class _PrinterPickerDialogState extends State<_PrinterPickerDialog> {
  List<PrinterOption> _options = const [];
  final List<PrinterOption> _manual = [];
  String? _selected;

  /// Chế độ nhiều máy: các khoá đã tick.
  final Set<String> _checked = {};
  bool _scanning = false;
  bool _settingUp = false;
  List<String> _networks = const [];

  /// Máy in USB hệ điều hành thấy nhưng chưa dùng được (lý do + cách xử lý).
  List<String> _usbHints = const [];

  @override
  void initState() {
    super.initState();
    _selected = widget.multi || widget.current.isEmpty ? null : widget.current;
    unawaited(_scan());
  }

  /// Địa chỉ đã bắt đầu đọc model / loại máy (mỗi máy chỉ một lần dù danh sách cập nhật nhiều lần).
  final Set<String> _identified = {};

  /// Model / loại máy đã đọc được theo địa chỉ: danh sách máy in được thay bằng bản mới (hiện dần,
  /// rồi kết quả cuối) thì áp lại — thẻ không mất tên model / nhãn loại đã hiện.
  final Map<String, String> _models = {};
  final Map<String, PrinterType> _types = {};
  final Map<String, String> _macs = {};

  List<PrinterOption> _decorate(List<PrinterOption> list) {
    var out = list;
    for (final e in _models.entries) {
      out = PrinterPickerList.withModel(out, e.key, e.value);
    }
    for (final e in _types.entries) {
      out = PrinterPickerList.withType(out, e.key, e.value);
    }
    for (final e in _macs.entries) {
      out = PrinterPickerList.withMac(out, e.key, e.value);
    }
    return out;
  }

  /// Tên model rồi loại máy in (tem / hoá đơn) của từng máy mới thấy: thẻ hiện "Xprinter
  /// XP-420B · Máy in tem" ngay lúc chọn, khỏi chọn nhầm. Máy USB tự báo loại qua chuỗi định danh
  /// IEEE 1284.
  void _identifyNew(List<PrinterOption> found) {
    for (final o in found) {
      if (o.address.isEmpty || !_identified.add(o.address)) continue;
      if (o.kind == PrinterOptionKind.lan) unawaited(_identify(o.address));
      if (o.kind == PrinterOptionKind.usb) unawaited(_identifyUsb(o));
    }
  }

  Future<void> _scan() async {
    setState(() => _scanning = true);
    _identified.clear();
    final d = widget.discovery;
    var found = const <PrinterOption>[];
    if (d is ProgressivePrinterDiscovery) {
      // Máy in hiện dần (USB trước, mạng tới đâu thấy tới đó) — không chờ quét hết dải mạng.
      await for (final partial in d.findStream()) {
        if (!mounted) return;
        found = partial;
        setState(() => _options = _decorate(partial));
        _identifyNew(partial);
      }
    } else {
      found = await d.find();
    }
    final networks = await d.scannedNetworks();
    final hints = d is ProgressivePrinterDiscovery
        ? await d.usbHints()
        : const <String>[];
    if (!mounted) return;
    setState(() {
      _networks = networks;
      _usbHints = hints;
      _options = _decorate(found);
      _scanning = false;
      if (widget.multi) {
        // Chỉ có một máy chưa dùng thì tick sẵn.
        final free = _all
            .where((o) => !_isCurrent(o) && !_isAdded(o) && !o.blocked)
            .toList();
        if (_checked.isEmpty && free.length == 1) _checked.add(free.first.key);
      } else {
        _selected = PrinterPickerList.preselect(_all, _selected);
      }
    });
    _identifyNew(found);
  }

  /// Đọc model (không gửi gì vào cổng in) rồi hỏi trạng thái để biết máy in tem hay hoá
  /// đơn; cập nhật thẻ máy in ở [address].
  Future<void> _identify(String address) async {
    final model = await widget.discovery.modelOf(address);
    if (!mounted) return;
    if (model != null) {
      _models[address] = model;
      setState(() {
        _options = PrinterPickerList.withModel(_options, address, model);
        _manual.replaceRange(0, _manual.length, [
          for (final m in _manual)
            m.address == address
                ? PrinterOption.lan(
                    address,
                    manual: true,
                    model: model,
                    type: m.type,
                  )
                : m,
        ]);
      });
    }
    // MAC (bảng ARP) để biết máy này có phải máy đã thêm nhưng đổi IP không.
    if (!_macs.containsKey(address)) {
      final mac = await widget.discovery.macOf(address);
      if (!mounted) return;
      if (mac != null && mac.isNotEmpty) {
        _macs[address] = mac;
        setState(
          () => _options = PrinterPickerList.withMac(_options, address, mac),
        );
      }
    }
    final type = await widget.discovery.typeOf(address, model: model);
    if (!mounted || type == null) return;
    _types[address] = type;
    setState(() {
      _options = PrinterPickerList.withType(_options, address, type);
      _manual.replaceRange(0, _manual.length, [
        for (final m in _manual) m.address == address ? m.withType(type) : m,
      ]);
    });
  }

  Future<void> _identifyUsb(PrinterOption o) async {
    final type = await widget.discovery.typeOf(o.address, model: o.title);
    if (!mounted || type == null) return;
    _types[o.address] = type;
    setState(
      () => _options = PrinterPickerList.withType(_options, o.address, type),
    );
  }

  /// Cho máy in [o] kêu bíp để nhận ra đó là máy nào.
  /// Lần bíp thứ mấy của từng máy trong chuỗi "không nghe thấy → bấm loa lần nữa" (hết 30 giây không bấm
  /// thì về cách đầu).
  final Map<String, (int, DateTime)> _beeps = {};

  /// Máy [o] đang IP tĩnh (tắt DHCP) thì bật DHCP rồi tải lại máy theo IP mới (danh sách, lựa chọn,
  /// model / loại / MAC). Trả địa chỉ dùng tiếp (đổi khi router cấp IP khác). Máy USB / đã DHCP: nguyên vẹn.
  Future<String> _ensureDhcp(PrinterOption o) async {
    if (o.kind != PrinterOptionKind.lan || o.address.isEmpty) return o.address;
    final r = await widget.discovery.ensureDhcp(o.address);
    if (!mounted) return r.address;
    final messenger = ScaffoldMessenger.of(context);
    if (r.failed) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Máy in "${o.title}" đang dùng IP tĩnh (tắt DHCP) nhưng chưa bật được DHCP — hãy bật trong cài đặt mạng của máy in.',
          ),
        ),
      );
      return o.address;
    }
    if (!r.enabled) return o.address;
    if (r.address != o.address) _replaceAddress(o.address, r.address);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Đã bật DHCP cho "${o.title}" (trước đó dùng IP tĩnh). IP hiện tại: ${r.address}',
        ),
      ),
    );
    return r.address;
  }

  /// Máy đổi IP (VD sau khi bật DHCP): thay địa chỉ ở mọi nơi rồi đọc lại model / loại / MAC ở IP mới.
  void _replaceAddress(String from, String to) {
    PrinterOption move(PrinterOption o) => o.address == from
        ? PrinterOption.lan(
            to,
            manual: false,
            model: _models[from],
            type: o.type,
            mac: o.mac,
          )
        : o;
    setState(() {
      _options = [for (final o in _options) move(o)];
      _manual.replaceRange(0, _manual.length, [
        for (final m in _manual) move(m),
      ]);
      if (_selected == from) _selected = to;
      if (_checked.remove(from)) _checked.add(to);
      for (final map in [_models, _types, _macs]) {
        final v = map.remove(from);
        if (v != null) map[to] = v;
      }
      _identified
        ..remove(from)
        ..add(to);
    });
    unawaited(_identify(to));
  }

  /// Bíp máy [o]. Bấm lại (trong 30 giây) khi không nghe thấy thì thử cách khác ([PrinterBeepPlan]) — máy
  /// chưa rõ loại hay nhận sai loại vẫn có cách bíp được. (Thông báo hiện dưới hộp thoại nên không đặt nút
  /// bấm trong thông báo được — khách bấm lại chính nút loa.)
  Future<void> _beep(PrinterOption o) async {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    // Máy IP tĩnh: bật DHCP trước rồi bíp ở IP mới.
    final address = await _ensureDhcp(o);
    if (!mounted) return;
    if (address != o.address) {
      o = _all.firstWhere((x) => x.address == address, orElse: () => o);
    }
    final prev = _beeps[o.address];
    final attempt =
        prev != null &&
            DateTime.now().difference(prev.$2) < const Duration(seconds: 30)
        ? prev.$1
        : 0;
    final error = await widget.discovery.beep(
      o.address,
      type: o.type,
      attempt: attempt,
    );
    if (error == null) _beeps[o.address] = (attempt + 1, DateTime.now());
    final style = PrinterBeepPlan.styleFor(o.type, attempt);
    final more = PrinterBeepPlan.hasMore(o.type, attempt);
    messenger.showSnackBar(
      SnackBar(
        duration: Duration(seconds: error == null ? 7 : 8),
        content: Text(
          error ??
              'Đã gửi ${PrinterBeepPlan.describe(style)} tới "${o.title}". Nghe thấy '
                  'tiếng bíp là đúng máy in đó. ${more ? 'Không nghe thấy: bấm loa lần nữa để thử cách khác.' : 'Vẫn không nghe thấy: máy có thể không có còi.'}',
        ),
      ),
    );
  }

  List<PrinterOption> get _all => PrinterPickerList.merge(
    found: _options,
    manual: _manual,
    current: widget.current,
    missing: widget.discovery.missing,
  );

  bool _isCurrent(PrinterOption o) =>
      o.address.isNotEmpty && o.address == widget.current;

  /// Máy [o] đã có trong trạm (máy in chính hoặc máy đã thêm) — thêm lại không được.
  bool _isAdded(PrinterOption o) =>
      (o.address.isNotEmpty && widget.added.contains(o.address)) ||
      _macAdded(o.mac);

  bool _macAdded(String? mac) {
    final m = (mac ?? '').trim().toUpperCase().replaceAll('-', ':');
    return m.isNotEmpty && widget.addedMacs.contains(m);
  }

  /// Hiện trạng thái kết nối cho máy đang dùng / đã thêm (khi có nguồn trạng thái).
  bool _showsConnection(PrinterOption o) =>
      widget.connectedOf != null && (_isCurrent(o) || _isAdded(o));

  Widget _tile(PrinterOption o, bool? connected) => PrinterOptionTile(
    option: o,
    connected: connected,
    selected: widget.multi ? _checked.contains(o.key) : o.key == _selected,
    current: _isCurrent(o),
    added: _isAdded(o),
    multi: widget.multi,
    onBeep: o.address.isNotEmpty && !o.blocked
        ? () => unawaited(_beep(o))
        : null,
    // Máy đang dùng không thêm lại được.
    onTap: o.blocked || (widget.multi && (_isCurrent(o) || _isAdded(o)))
        ? null
        : () => widget.multi ? _toggle(o) : setState(() => _selected = o.key),
  );

  void _toggle(PrinterOption o) => setState(() {
    if (!_checked.remove(o.key)) _checked.add(o.key);
  });

  void _addManual(String address) {
    setState(() {
      if (!_all.any((o) => o.address == address)) {
        _manual.insert(0, PrinterOption.lan(address, manual: true));
      }
      if (widget.multi) {
        if (address != widget.current && !widget.added.contains(address)) {
          _checked.add(address);
        }
      } else {
        _selected = address;
      }
    });
    // Máy nhập tay cũng nhận ra model + loại như máy dò thấy.
    unawaited(_identify(address));
  }

  /// Nhiều máy: cài đặt máy USB chưa cài, trả địa chỉ các máy dùng được.
  Future<void> _confirmMany() async {
    final picked = [
      for (final o in _all)
        if (_checked.contains(o.key)) o,
    ];
    if (picked.isEmpty) return;
    setState(() => _settingUp = true);
    final addresses = <String>[];
    final failed = <String>[];
    for (final o in picked) {
      if (!o.needsSetup) {
        addresses.add(await _ensureDhcp(o));
        continue;
      }
      final address = await widget.discovery.setupUsb(o.setupPort!);
      if (address != null) {
        addresses.add(address);
      } else {
        failed.add(o.title);
      }
    }
    if (!mounted) return;
    setState(() => _settingUp = false);
    if (failed.isNotEmpty) {
      final why = widget.discovery.setupError ?? 'máy tính cần quyền quản trị';
      final text = 'Chưa cài được máy in USB ${failed.join(', ')} — $why';
      if (addresses.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(text)));
        await _scan();
        return;
      }
      PrintAgentModule.host.notify(text, level: AgentNoticeLevel.warning);
    }
    Navigator.of(context).pop(addresses);
  }

  Future<void> _confirm() async {
    if (widget.multi) return _confirmMany();
    final option = _all.where((o) => o.key == _selected).firstOrNull;
    if (option == null) return;
    if (!option.needsSetup) {
      // Chọn máy IP tĩnh: bật DHCP rồi dùng IP mới.
      setState(() => _settingUp = true);
      final address = await _ensureDhcp(option);
      if (!mounted) return;
      Navigator.of(context).pop(address);
      return;
    }
    setState(() => _settingUp = true);
    final address = await widget.discovery.setupUsb(option.setupPort!);
    if (!mounted) return;
    setState(() => _settingUp = false);
    if (address != null) {
      Navigator.of(context).pop(address);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.discovery.setupError ??
              'Chưa cài được máy in USB này — máy tính cần quyền quản trị',
        ),
      ),
    );
    await _scan();
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    return Dialog(
      elevation: 0,
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 640),
        child: GlassSurface(
          radius: GlassRadius.sheet,
          blur: GlassBlur.bar,
          fill: GlassColors.glassFillStrong,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PrinterPickerHeader(
                  scanning: _scanning,
                  onRescan: () => unawaited(_scan()),
                ),
                const SizedBox(height: 16),
                // Danh sách + nhập IP tay cuộn chung: nội dung cao (gợi ý, ô nhập IP) không
                // làm hộp tràn khỏi cửa sổ, nút "Dùng máy in này" luôn thấy.
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (all.isEmpty)
                          PrinterPickerEmpty(
                            scanning: _scanning,
                            networks: _networks,
                          )
                        else
                          for (var i = 0; i < all.length; i++) ...[
                            if (i > 0) const SizedBox(height: 8),
                            // Chỉ máy đã có trong trạm mới đọc trạng thái sống (Obx): GetX báo lỗi
                            // nếu Obx không đọc biến Rx nào.
                            if (_showsConnection(all[i]))
                              Obx(
                                () => _tile(
                                  all[i],
                                  widget.connectedOf!(all[i].address),
                                ),
                              )
                            else
                              _tile(all[i], null),
                          ],
                        if (_usbHints.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          PrinterUsbHints(hints: _usbHints),
                        ],
                        const SizedBox(height: 12),
                        ManualIpField(
                          discovery: widget.discovery,
                          onFound: _addManual,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (widget.current.isNotEmpty && !widget.multi)
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(''),
                        style: TextButton.styleFrom(
                          foregroundColor: AgentColors.error,
                        ),
                        child: const Text('Bỏ chọn máy in'),
                      ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Huỷ'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed:
                          (widget.multi
                                  ? _checked.isEmpty
                                  : _selected == null) ||
                              _settingUp
                          ? null
                          : () => unawaited(_confirm()),
                      child: _settingUp
                          ? AgentSpinner(size: 16, color: Colors.white)
                          : Text(
                              widget.multi
                                  ? 'Thêm ${_checked.length} máy in'
                                  : 'Dùng máy in này',
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
