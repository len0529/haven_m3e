import 'package:material_ui/material_ui.dart';

import '../state/app_settings.dart';

/// Text that carries both languages (e.g. activity log entries shown later).
typedef Bi = ({String zh, String en});

/// UI text: `context.tr('中文', 'English')`.
///
/// With only two languages, writing both at the call site reads better than a key table.
extension Tr on BuildContext {
  bool get isEn => SettingsScope.of(this).language == AppLanguage.en;

  String tr(String zh, String en) => isEn ? en : zh;

  String bi(Bi text) => isEn ? text.en : text.zh;

  /// Names of built-in data (rooms, devices, scenes); user-chosen names are shown as is.
  String name(String zh) => isEn ? enName(zh) : zh;
}

/// English for a built-in name; falls back to the original string.
String enName(String zh) => _names[zh] ?? zh;

const List<String> kWeekdaysZh = <String>['一', '二', '三', '四', '五', '六', '日'];
const List<String> kWeekdaysEn = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

const Map<String, String> _names = <String, String>{
  // Rooms
  '客廳': 'Living room',
  '主臥': 'Bedroom',
  '廚房': 'Kitchen',
  '浴室': 'Bathroom',
  '車庫': 'Garage',
  // Devices
  '主燈': 'Ceiling light',
  '落地燈': 'Floor lamp',
  '客廳冷氣': 'Living room AC',
  '環繞音響': 'Surround sound',
  '電視': 'TV',
  '床頭燈': 'Bedside lamp',
  '臥室冷氣': 'Bedroom AC',
  '電動窗簾': 'Blinds',
  '吧台吊燈': 'Bar pendant',
  '抽油煙機': 'Range hood',
  '鏡前燈': 'Vanity light',
  '暖風機': 'Heater',
  '車庫門鎖': 'Garage lock',
  '監視器': 'Camera',
  '大門鎖': 'Front door lock',
  // Scenes
  '起床': 'Wake up',
  '出門': 'Head out',
  '回家': 'Arrive home',
  '電影之夜': 'Movie night',
  '晚安': 'Good night',
  '離家節能': 'Away saver',
  '午睡': 'Nap',
  '料理模式': 'Cooking',
};
