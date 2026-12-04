import 'package:get/get.dart';

/// Lời đời thường cho người bán hàng ở app máy tính. Chỉ áp cho app máy tính
/// (ghi đè bảng dịch của module); app EasyPOS giữ chữ của nó.
abstract final class DesktopWording {
  static const Map<String, String> vi = {
    'printerSetting_agentDoctorTitle': 'Tình trạng trạm in',
    'printerSetting_agentDoctorAllGood': 'Mọi thứ đều ổn',
    'printerSetting_agentDoctorIssues': 'Có @count việc cần xem',
    'printerSetting_agentDoctorInternet': 'Kết nối Internet',
    'printerSetting_agentDoctorInternetOk': 'Đang kết nối tốt',
    'printerSetting_agentDoctorInternetDown':
        'Mất mạng — kiểm tra Wi-Fi hoặc dây mạng của máy này',
    'printerSetting_agentDoctorInternetWait': 'Đang kết nối…',
    'printerSetting_agentDoctorLan': 'Máy bán hàng trong quán',
    'printerSetting_agentDoctorLanOk': 'Gửi phiếu nhanh được',
    'printerSetting_agentDoctorLanOff': 'Máy khác vẫn in được nhưng chậm hơn',
    'printerSetting_agentDoctorPrinters': 'Máy in',
    'printerSetting_agentDoctorPrintersOk': '@ok trên @total máy in dùng được',
    'printerSetting_agentDoctorPrintersNone':
        'Chưa có máy in — bấm dấu + để thêm máy in',
    'printerSetting_agentDoctorRole': 'Vai trò của máy này',
    'printerSetting_agentDoctorPrimary': 'Máy này đang in chính cho quán',
    'printerSetting_agentDoctorStandby':
        'Máy dự phòng — máy khác trong quán đang in chính',
  };

  /// Gọi sau `PrintAgentModule.init` (bảng của module đã gộp vào GetX).
  static void apply() {
    final current = Get.translations['vi_VN'] ?? const <String, String>{};
    Get.addTranslations({
      'vi_VN': {...current, ...vi},
    });
  }
}
