import 'package:material_ui/material_ui.dart';

/// 읽는 사람이 쉰 살에서 예순 살 사이라는 전제가 들어간 테마.
///
/// 기본값에서 바꾼 것은 셋이다. 본문 글자를 키웠고, 버튼의 최소 높이를
/// 올렸으며(손가락이 정확하지 않아도 눌리게), 입력칸 여백을 넓혔다.
/// 더 꾸미지 않는다 — 장식이 늘수록 눌러야 할 것을 찾기 어려워진다.
///
/// 밝게·어둡게 두 벌을 같은 함수로 만든다. 글자 크기와 버튼 높이는 두
/// 테마가 같아야 하는데, 따로 쓰면 한쪽만 고치는 일이 생긴다.
///
/// 기본값은 기기 설정을 따르는 것이다([ThemeMode.system]). 매일 같은 자리를
/// 눌러야 하는 사람에게 누를 것을 하나 더 만들지 않으려는 것이고, 밤에 열면
/// 알아서 어두워진다. 토글은 홈 구석에만 둔다.
abstract final class AppTheme {
  static const _seed = Color(0xFF2E5C8A);

  /// 버튼과 보기 칸의 최소 높이. Material 기본(48)보다 크다.
  static const minTapHeight = 64.0;

  static ThemeData get lightTheme => _build(Brightness.light);

  static ThemeData get darkTheme => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seed,
        brightness: brightness,
      ),
      useMaterial3: true,
    );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
          fontSize: 32,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 22),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 20),
        labelLarge: base.textTheme.labelLarge?.copyWith(fontSize: 22),
      ),
      appBarTheme: AppBarTheme(
        titleTextStyle: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: base.colorScheme.onSurface,
        ),
        foregroundColor: base.colorScheme.onSurface,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(minTapHeight),
          textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(minTapHeight),
          textStyle: const TextStyle(fontSize: 22),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          // 여기만 `Size.fromHeight`가 아니다. 그걸 쓰면 너비가 무한이 되어
          // 글자만 있는 버튼('하나 지우기', '힌트 보기')이 줄 전체를 차지한다.
          // 높이 규칙은 그대로 지키되 너비는 내용에 맞춘다.
          minimumSize: const Size(0, minTapHeight),
          textStyle: const TextStyle(fontSize: 20),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      ),
    );
  }
}
