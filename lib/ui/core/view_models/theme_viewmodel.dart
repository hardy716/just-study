import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/settings/settings_repository.dart';

/// 앱 전체의 테마 상태.
///
/// 화면 하나에 묶이지 않는 유일한 ViewModel이라 `config/dependencies.dart`가
/// 만든다. 나머지 ViewModel은 라우터가 화면마다 새로 만든다.
///
/// 생성자에서 저장된 값을 **동기로** 읽는다. 비동기로 읽으면 기본 테마로
/// 한 프레임 그린 뒤 저장된 테마로 바뀌는 깜빡임이 보인다 —
/// `main()`이 `SharedPreferencesService.load()`를 미리 기다리는 이유다.
class ThemeViewModel extends ChangeNotifier {
  ThemeViewModel({required SettingsRepository settingsRepository})
      : _settingsRepository = settingsRepository,
        _themeMode = settingsRepository.themeMode ?? ThemeMode.system;

  final SettingsRepository _settingsRepository;

  ThemeMode _themeMode;

  /// 지금 적용할 테마. 한 번도 고르지 않았으면 [ThemeMode.system]이다.
  ThemeMode get themeMode => _themeMode;

  /// 지금 화면이 어두운지. 토글 아이콘이 이 값을 본다.
  ///
  /// [ThemeMode.system]일 때는 기기 설정을 봐야 하므로 [platformBrightness]를
  /// 받는다 — ViewModel이 `MediaQuery`를 직접 읽으면 위젯 트리에 묶인다.
  bool isDark(Brightness platformBrightness) => switch (_themeMode) {
        ThemeMode.dark => true,
        ThemeMode.light => false,
        ThemeMode.system => platformBrightness == Brightness.dark,
      };

  /// 밝게 ↔ 어둡게. 한 번 누르면 기기 설정을 따르지 않고 고정된다 —
  /// 눌렀는데 아무 일도 일어나지 않으면 고장으로 보인다.
  Future<void> toggle(Brightness platformBrightness) =>
      setThemeMode(
        isDark(platformBrightness) ? ThemeMode.light : ThemeMode.dark,
      );

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;

    _themeMode = mode;
    notifyListeners();

    // 저장 실패가 화면을 막지는 않는다. 다음에 열 때 기기 설정으로
    // 돌아갈 뿐, 지금 보고 있는 테마는 이미 바뀌었다.
    await _settingsRepository.setThemeMode(mode);
  }
}
