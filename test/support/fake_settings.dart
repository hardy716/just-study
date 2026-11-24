import 'package:just_study/data/repositories/settings/settings_repository.dart';
import 'package:just_study/ui/core/view_models/theme_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// 메모리에만 남는 [SettingsRepository]. 화면 테스트가 쓴다.
class FakeSettingsRepository implements SettingsRepository {
  ThemeMode? _mode;

  @override
  ThemeMode? get themeMode => _mode;

  @override
  Future<void> setThemeMode(ThemeMode mode) async => _mode = mode;
}

/// 홈 화면은 전역 [ThemeViewModel]을 읽는다. 화면만 세우는 테스트도
/// 그것을 끼워 줘야 한다 — 운영에서는 `config/dependencies.dart`가 한다.
Widget withTheme(Widget child) => ChangeNotifierProvider(
      create: (_) => ThemeViewModel(
        settingsRepository: FakeSettingsRepository(),
      ),
      child: child,
    );
