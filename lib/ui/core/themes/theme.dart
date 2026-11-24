import 'package:material_ui/material_ui.dart';

/// 읽는 사람이 쉰 살에서 예순 살 사이라는 전제가 들어간 테마.
///
/// 기본값에서 바꾼 것은 넷이다. 글자 크기 단계를 정했고, 버튼의 최소 높이를
/// 올렸으며(손가락이 정확하지 않아도 눌리게), 모서리 반경을 하나로 통일했고,
/// 입력칸 여백을 넓혔다. 더 꾸미지 않는다 — 장식이 늘수록 눌러야 할 것을
/// 찾기 어려워진다.
///
/// **크기 단계가 다섯인 이유.** 전에는 20·22·24·26·28·32·40·48·56 아홉 가지를
/// 썼는데, 20→22는 1.10배, 22→24는 1.09배다. 타이포그래피에서 1.15배 미만은
/// 사람 눈이 '다른 단계'로 보지 못한다. 그래서 제목인지 본문인지 힌트인지
/// 크기로 구분되지 않고 전부 '큰 글씨' 한 덩어리로 뭉쳤다. 아래 다섯은
/// 이웃한 단계끼리 1.2배 이상 벌려 두었다.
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

  /// 글자 크기 다섯 단계. 이웃한 단계는 1.2배 이상 벌어져 있다 —
  /// 그래야 눈이 다른 단계로 읽는다.
  ///
  /// 화면에서 `TextStyle(fontSize: ...)`를 직접 쓰지 말고 이 상수나
  /// `Theme.of(context).textTheme.*`을 쓴다. 직접 쓰면 단계가 또 늘어난다.
  static const fontHint = 20.0; // 보조 설명, 힌트
  static const fontBody = 24.0; // 본문, 버튼 글자
  static const fontTitle = 30.0; // 화면 제목, 지시문, 결과
  static const fontHeadline = 38.0; // 홈 제목, 남은 시간
  static const fontDisplay = 48.0; // 문제의 주인공(큰 숫자·낱말)

  /// 간격 여섯 단계.
  ///
  /// 전에는 2·3·4·8·10·12·16·20·24·28·32·36·40·48·56·96 열여섯 가지가 섞여
  /// 있었다. 10과 12, 20과 24처럼 눈으로 구분되지 않는 차이가 여럿이었는데,
  /// 그건 고른 값이 아니라 그때그때 적어 넣은 값이라는 뜻이다. 간격이
  /// 제각각이면 화면마다 리듬이 달라지고, 그 어긋남이 '대충 만들었다'로
  /// 읽힌다.
  ///
  /// 새 간격이 필요하면 여기에 **더하지 말고** 아래 중에서 고른다.
  static const gapXs = 4.0;
  static const gapSm = 8.0;
  static const gapMd = 16.0;
  static const gapLg = 24.0;
  static const gapXl = 40.0;

  /// 모서리 반경. 하나뿐이다.
  ///
  /// 전에는 넷이 섞여 있었다 — 버튼은 Material 기본값인 알약(Stadium),
  /// 입력칸은 `TextField` 기본값인 거의 각진 모서리, 거기에 `circular(12)`와
  /// `circular(999)`가 더해졌다. 시계 화면에서는 각진 입력칸 바로 아래
  /// 완전한 알약 버튼이 놓였다. 둘 다 '고른 값'이 아니라 '안 고른 값'이다.
  static const radius = 16.0;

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
        displaySmall: base.textTheme.displaySmall?.copyWith(
          fontSize: fontDisplay,
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
          fontSize: fontHeadline,
          fontWeight: FontWeight.w700,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontSize: fontTitle,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: fontBody),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: fontHint),
        labelLarge: base.textTheme.labelLarge?.copyWith(fontSize: fontBody),
      ),
      appBarTheme: AppBarTheme(
        titleTextStyle: TextStyle(
          fontSize: fontBody,
          fontWeight: FontWeight.w600,
          color: base.colorScheme.onSurface,
        ),
        foregroundColor: base.colorScheme.onSurface,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(minTapHeight),
          shape: _shape,
          textStyle: const TextStyle(
            fontSize: fontBody,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(minTapHeight),
          shape: _shape,
          textStyle: const TextStyle(fontSize: fontBody),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          // 여기만 `Size.fromHeight`가 아니다. 그걸 쓰면 너비가 무한이 되어
          // 글자만 있는 버튼('하나 지우기', '힌트 보기')이 줄 전체를 차지한다.
          // 높이 규칙은 그대로 지키되 너비는 내용에 맞춘다.
          minimumSize: const Size(0, minTapHeight),
          shape: _shape,
          textStyle: const TextStyle(fontSize: fontHint),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(radius)),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: gapMd, vertical: gapLg),
      ),
    );
  }

  static const _shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(radius)),
  );
}
