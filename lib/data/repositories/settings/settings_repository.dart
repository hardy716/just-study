import 'package:material_ui/material_ui.dart';

/// 기기에 남는 설정의 단일 진실.
///
/// 추상 타입인 이유는 소비자가 구현을 몰라야 하기 때문이다. 지금은 로컬
/// 저장소 하나뿐이지만, 어느 구현을 끼울지 고르는 자리는
/// `config/dependencies.dart` 한 곳이다.
abstract class SettingsRepository {
  /// 사용자가 고른 테마. 고른 적이 없으면 null — 기기 설정을 따른다.
  ThemeMode? get themeMode;

  Future<void> setThemeMode(ThemeMode mode);
}
