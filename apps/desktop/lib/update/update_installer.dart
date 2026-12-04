import 'dart:io';

/// Cài bộ cài đã tải xong rồi mở lại Agent. Chạy SAU khi Agent thoát (bộ cài thay file đang dùng), nên lệnh
/// cài chạy ở tiến trình riêng, tách khỏi Agent.
abstract interface class UpdateInstaller {
  /// Bắt đầu cài [file]; `true` = đã giao việc cho tiến trình riêng (Agent nên thoát ngay), `false` = không
  /// cài tự động được (khách cài tay).
  Future<bool> install(File file);
}

/// Dựng lệnh cài cho từng hệ điều hành (thuần — kiểm thử được).
abstract final class UpdateCommands {
  /// Windows: tệp `.cmd` chờ Agent thoát, chạy bộ cài ngầm (`/VERYSILENT`, hỏi quyền quản trị một lần qua
  /// UAC) kèm `/RESTART=1` (bộ cài mở lại Agent), rồi tự xoá.
  static String windowsScript(String setupPath) =>
      '@echo off\r\n'
      'timeout /t 2 /nobreak >nul\r\n'
      'start "" /wait "$setupPath" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /RESTART=1\r\n'
      'del "%~f0"\r\n';

  /// Linux: chờ Agent thoát, cài `.deb` bằng quyền quản trị (`pkexec` hỏi mật khẩu bằng hộp thoại hệ
  /// thống), rồi mở lại Agent. Tham số truyền riêng (`$1` = .deb, `$2` = chương trình) nên đường dẫn có
  /// khoảng trắng vẫn đúng.
  static const String linuxScript =
      'sleep 2; pkexec apt-get install -y "\$1" && '
      'nohup "\$2" >/dev/null 2>&1 &';

  /// macOS: chờ Agent thoát, gắn ảnh đĩa `.dmg`, chép bản mới ĐÈ lên app cũ (`$2`), bỏ cờ "tải từ
  /// internet" (quarantine) rồi mở lại. Tệp do chính Agent tải nên vốn không bị Gatekeeper chặn như tải
  /// bằng trình duyệt; khách khỏi gỡ bản cũ. Lỗi ở bước nào thì mở ảnh đĩa cho khách kéo thả tay.
  static const String macScript =
      'sleep 2; MNT="\$(mktemp -d)"; '
      'if hdiutil attach -nobrowse -noverify -mountpoint "\$MNT" "\$1" >/dev/null 2>&1 '
      '&& SRC="\$(ls -d "\$MNT"/*.app | head -n1)" && [ -d "\$SRC" ] '
      '&& rm -rf "\$2.new" && ditto "\$SRC" "\$2.new" '
      '&& rm -rf "\$2" && mv "\$2.new" "\$2"; then '
      'xattr -dr com.apple.quarantine "\$2" 2>/dev/null; '
      'hdiutil detach "\$MNT" -quiet >/dev/null 2>&1; open "\$2"; '
      'else hdiutil detach "\$MNT" -quiet >/dev/null 2>&1; open "\$1"; fi';
}

class WindowsUpdateInstaller implements UpdateInstaller {
  @override
  Future<bool> install(File file) async {
    try {
      final script = File('${file.parent.path}\\easypos_update.cmd')
        ..writeAsStringSync(UpdateCommands.windowsScript(file.path));
      await Process.start('cmd.exe', [
        '/c',
        script.path,
      ], mode: ProcessStartMode.detached);
      return true;
    } catch (_) {
      return false;
    }
  }
}

class LinuxUpdateInstaller implements UpdateInstaller {
  @override
  Future<bool> install(File file) async {
    try {
      // Không có pkexec (máy không có polkit): không cài tự động được — khách cài tay.
      final has = await Process.run('which', ['pkexec']);
      if (has.exitCode != 0) return false;
      await Process.start('sh', [
        '-c',
        UpdateCommands.linuxScript,
        'easypos-update',
        file.path,
        Platform.resolvedExecutable,
      ], mode: ProcessStartMode.detached);
      return true;
    } catch (_) {
      return false;
    }
  }
}

class MacUpdateInstaller implements UpdateInstaller {
  MacUpdateInstaller(this.appBundle);

  /// Đường dẫn gói `.app` đang chạy (…/Agent.app).
  final String appBundle;

  @override
  Future<bool> install(File file) async {
    try {
      // Không ghi được vào thư mục chứa app (VD /Applications của tài khoản thường): khách cài tay.
      final probe = File('${Directory(appBundle).parent.path}/.easypos_w$pid');
      probe.writeAsStringSync('');
      probe.deleteSync();
      await Process.start('sh', [
        '-c',
        UpdateCommands.macScript,
        'easypos-update',
        file.path,
        appBundle,
      ], mode: ProcessStartMode.detached);
      return true;
    } catch (_) {
      return false;
    }
  }
}

/// Gói `.app` đang chạy (macOS), `null` khi chạy từ mã nguồn / test.
String? runningMacBundle() {
  final exe = Platform.resolvedExecutable;
  final i = exe.indexOf('.app/Contents/MacOS/');
  return i < 0 ? null : exe.substring(0, i + 4);
}

/// Bộ cài của hệ điều hành đang chạy; `null` = không tự cài (khách cài tay).
UpdateInstaller? platformUpdateInstaller() {
  if (Platform.isWindows) return WindowsUpdateInstaller();
  if (Platform.isLinux) return LinuxUpdateInstaller();
  if (Platform.isMacOS) {
    final b = runningMacBundle();
    return b == null ? null : MacUpdateInstaller(b);
  }
  return null;
}
