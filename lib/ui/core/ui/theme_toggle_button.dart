import 'package:material_ui/material_ui.dart';

import '../view_models/theme_viewmodel.dart';

/// 밝게 ↔ 어둡게 토글.
///
/// 아이콘은 **지금 상태가 아니라 누르면 될 상태**를 보여준다. 어두울 때
/// 해를 보여주면 "누르면 밝아진다"가 바로 읽힌다 — 달을 보여주면 지금이
/// 밤이라는 사실만 알려주고 무슨 일이 일어날지는 말해 주지 않는다.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key, required this.viewModel});

  final ThemeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final platformBrightness = MediaQuery.platformBrightnessOf(context);

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final isDark = viewModel.isDark(platformBrightness);

        return IconButton(
          iconSize: 28,
          icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
          tooltip: isDark ? '밝게' : '어둡게',
          onPressed: () => viewModel.toggle(platformBrightness),
        );
      },
    );
  }
}
