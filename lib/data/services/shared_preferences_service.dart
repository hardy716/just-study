import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 기기에 남는 설정을 읽고 쓰는 얇은 래퍼.
///
/// SDK를 아는 유일한 자리다. Repository는 이것만 보고, 화면은 Repository만
/// 본다 — SharedPreferences를 화면에서 직접 열면 저장 키가 여기저기 흩어진다.
class SharedPreferencesService {
  SharedPreferencesService(this._preferences);

  /// 비동기 초기화라 `main()`이 한 번 기다려 만든다. 첫 프레임부터 올바른
  /// 테마를 그리려면 설정이 `runApp` 전에 손에 있어야 한다.
  static Future<SharedPreferencesService> load() async =>
      SharedPreferencesService(await SharedPreferences.getInstance());

  final SharedPreferences _preferences;

  static const _themeModeKey = 'theme_mode';

  /// 저장된 테마. 고른 적이 없으면 null이다 — 그때는 기기 설정을 따른다.
  ThemeMode? get themeMode {
    final raw = _preferences.getString(_themeModeKey);
    if (raw == null) return null;

    return ThemeMode.values.where((m) => m.name == raw).firstOrNull;
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _preferences.setString(_themeModeKey, mode.name);
}
