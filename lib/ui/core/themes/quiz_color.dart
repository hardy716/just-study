import 'package:material_ui/material_ui.dart';

import '../../../domain/models/color_name.dart';

/// 색 이름에 실제 색을 붙인다.
///
/// `domain/`이 `dart:ui`를 모르기 때문에 이 자리가 따로 있다 —
/// `Difficulty`와 `difficultyColorOf`가 갈라져 있는 것과 같다.
///
/// **테마마다 두 벌이다.** 낱말이 이 색으로 칠해져 화면에 뜨므로, 라이트
/// 에서는 전부 배경보다 어두워야 하고 다크에서는 전부 밝아야 한다. 한 벌로
/// 맞추려 하면 둘 다 만족하는 좁은 띠에 열 색을 욱여넣게 되어, 이웃 쌍의
/// 밝기 차이가 사라진다.
///
/// 기준을 4.5:1이 아니라 **3:1**로 잡았다. `difficulty_color.dart`는 "큰
/// 글씨 기준을 써도 되지만 그 여유를 쓰지 않는다"고 적었는데, 여기서는
/// 쓴다. 낱말은 56px 굵은 글씨라 큰 글씨 기준에 확실히 들어가고, 4.5를
/// 강요하면 라이트의 노랑이 `#7A6400` 언저리로 내려가 갈색과 구별되지
/// 않는다 — 색을 고르는 과제에서 색을 못 알아보게 만들면 기준을 지킨
/// 의미가 없다.
///
/// 이웃 쌍(빨강·분홍처럼)은 색조를 붙이고 **밝기를 벌렸다.** 정상 시각에는
/// 헷갈리고, 적록 색각 이상인 분은 밝기로 가를 수 있다. 그 수치는
/// `quiz_color_test.dart`가 지킨다.
Color quizColorOf(ColorName name, Brightness brightness) =>
    brightness == Brightness.dark ? _dark[name]! : _light[name]!;

/// 라이트 테마(배경 `#F8F9FF`). 전부 배경보다 어둡다.
///
/// 노랑이 짙은 금색으로 보이는 것은 어쩔 수 없다 — 거의 흰 배경에서
/// 읽히면서 노랗기까지 한 색은 없다. 다크에서는 제대로 노랗다.
const _light = <ColorName, Color>{
  ColorName.red: Color(0xFF8E0000),
  ColorName.pink: Color(0xFFD81B60),
  ColorName.orange: Color(0xFF824600),
  ColorName.yellow: Color(0xFF9A7D00),
  ColorName.green: Color(0xFF145A17),
  ColorName.lime: Color(0xFF4E8C1E),
  ColorName.blue: Color(0xFF0A3D91),
  ColorName.sky: Color(0xFF0277BD),
  ColorName.purple: Color(0xFF4A148C),
  ColorName.lavender: Color(0xFF9035C9),
};

/// 다크 테마(배경 `#111418`). 전부 배경보다 밝다.
///
/// **보라와 연보라는 손대지 마라.** 이 둘의 명도 대비가 1.84:1로, 테스트가
/// 요구하는 1.8에 2.4%밖에 여유가 없다. 나머지 열여덟 색은 20% 넘게 남는다.
/// 팔레트에서 유일하게 아슬한 자리이고, "보라를 좀 더 보라답게" 같은 손질
/// 한 번에 빨개진다.
const _dark = <ColorName, Color>{
  ColorName.red: Color(0xFFE53935),
  ColorName.pink: Color(0xFFFF9EC4),
  ColorName.orange: Color(0xFFE07A1F),
  ColorName.yellow: Color(0xFFFFE066),
  ColorName.green: Color(0xFF3EA14A),
  ColorName.lime: Color(0xFFB9F07A),
  ColorName.blue: Color(0xFF4D8FE8),
  ColorName.sky: Color(0xFF9FDCFF),
  ColorName.purple: Color(0xFFA765E0),
  ColorName.lavender: Color(0xFFD2A2FA),
};
