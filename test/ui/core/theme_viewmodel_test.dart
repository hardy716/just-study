import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/data/repositories/settings/settings_repository.dart';
import 'package:just_study/ui/core/view_models/theme_viewmodel.dart';
import 'package:material_ui/material_ui.dart';

/// 메모리에만 남는 [SettingsRepository].
class _InMemorySettings implements SettingsRepository {
  _InMemorySettings([this._mode]);

  ThemeMode? _mode;
  int writes = 0;

  @override
  ThemeMode? get themeMode => _mode;

  @override
  Future<void> setThemeMode(ThemeMode mode) async {
    _mode = mode;
    writes++;
  }
}

void main() {
  test('고른 적이 없으면 기기 설정을 따른다', () {
    final vm = ThemeViewModel(settingsRepository: _InMemorySettings());

    expect(vm.themeMode, ThemeMode.system);
  });

  test('저장된 값이 있으면 그것으로 시작한다', () {
    final vm = ThemeViewModel(
      settingsRepository: _InMemorySettings(ThemeMode.dark),
    );

    expect(vm.themeMode, ThemeMode.dark);
  });

  test('system일 때 어두운지는 기기 설정이 정한다', () {
    final vm = ThemeViewModel(settingsRepository: _InMemorySettings());

    expect(vm.isDark(Brightness.dark), isTrue);
    expect(vm.isDark(Brightness.light), isFalse);
  });

  test('명시적으로 고른 뒤에는 기기 설정을 보지 않는다', () async {
    final vm = ThemeViewModel(
      settingsRepository: _InMemorySettings(ThemeMode.light),
    );

    // 기기가 어두워도 밝게 유지된다.
    expect(vm.isDark(Brightness.dark), isFalse);
  });

  test('토글하면 반대로 가고 저장된다', () async {
    final settings = _InMemorySettings();
    final vm = ThemeViewModel(settingsRepository: settings);

    // 기기가 밝으니 지금은 밝다 → 누르면 어두워진다.
    await vm.toggle(Brightness.light);

    expect(vm.themeMode, ThemeMode.dark);
    expect(settings.themeMode, ThemeMode.dark);
    expect(settings.writes, 1);
  });

  test('어두울 때 토글하면 밝아진다', () async {
    final vm = ThemeViewModel(
      settingsRepository: _InMemorySettings(ThemeMode.dark),
    );

    await vm.toggle(Brightness.light);

    expect(vm.themeMode, ThemeMode.light);
  });

  test('바뀌면 알리고, 같은 값이면 알리지 않는다', () async {
    final vm = ThemeViewModel(settingsRepository: _InMemorySettings());
    var notified = 0;
    vm.addListener(() => notified++);

    await vm.setThemeMode(ThemeMode.dark);
    await vm.setThemeMode(ThemeMode.dark);

    expect(notified, 1);
  });
}
