import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config/dependencies.dart';
import 'data/services/shared_preferences_service.dart';
import 'routing/router.dart';
import 'ui/core/themes/theme.dart';
import 'ui/core/view_models/theme_viewmodel.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 주소에서 `#`을 없앤다. 기본값(해시 전략)이면 /#/quiz/clock 처럼 보이고,
  // 주소를 복사해 보내거나 북마크할 때 읽기 어렵다. 이 전략은 서버가 모든
  // 경로를 index.html로 돌려줘야 동작하는데, firebase.json의 rewrites가
  // 그 일을 한다.
  usePathUrlStrategy();

  // 테마를 첫 프레임부터 올바르게 그리려면 설정이 runApp 전에 손에 있어야
  // 한다. 여기서 기다리지 않고 ViewModel이 비동기로 읽으면, 기본 테마로
  // 한 프레임 그린 뒤 저장된 테마로 바뀌는 깜빡임이 보인다.
  final preferences = await SharedPreferencesService.load();

  runApp(
    MultiProvider(
      // 배선은 전부 config/dependencies.dart에 있다.
      providers: providers(sharedPreferences: preferences),
      child: const JustStudyApp(),
    ),
  );
}

/// 앱 루트.
///
/// `StatefulWidget`인 이유는 라우터를 **한 번만** 만들기 위해서다. build에서
/// `appRouter()`를 부르면 다시 그릴 때마다 새 GoRouter가 생겨 보고 있던
/// 화면이 `initialLocation`으로 되돌아간다. 테마를 바꾸면 이 위젯이 다시
/// 그려지므로 실제로 일어나는 일이다.
class JustStudyApp extends StatefulWidget {
  const JustStudyApp({super.key});

  @override
  State<JustStudyApp> createState() => _JustStudyAppState();
}

class _JustStudyAppState extends State<JustStudyApp> {
  late final GoRouter _router = appRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // MaterialApp 전체가 다시 그려져야 하는 변화라 범위를 좁히지 않는다.
    final themeMode = context.watch<ThemeViewModel>().themeMode;

    return MaterialApp.router(
      title: '바로 공부',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: _router,
    );
  }
}
