/// 과제에 쓰는 색 이름 열 가지.
///
/// **색값은 여기 없다.** 이름만 들고, 실제 색은 `ui/core/themes/quiz_color.dart`
/// 가 테마에 맞춰 붙인다 — `Difficulty`와 `difficultyColorOf`가 갈라져
/// 있는 것과 같은 이유다. 이 계층을 순수 Dart로 두어야 위젯 없이 테스트할 수
/// 있기 때문이다.
///
/// 열 가지를 **다섯 쌍**으로 묶었다. 쌍 안의 둘은 색조가 이웃이라
/// 어려움에서 함께 내면 헷갈리고, 대신 밝기를 벌려 뒀다 — 적록 색각
/// 이상인 분도 밝기로는 가를 수 있게 하기 위해서다. 그 밝기 차이는
/// 색값에 들어 있으므로 `quiz_color_test.dart`가 지킨다.
enum ColorName {
  red('빨강'),
  pink('분홍'),
  orange('주황'),
  yellow('노랑'),
  green('초록'),
  lime('연두'),
  blue('파랑'),
  sky('하늘'),
  purple('보라'),
  lavender('연보라');

  const ColorName(this.label);

  /// 화면에 낱말로 뜨는 한글 이름.
  final String label;

  /// 색조가 가장 가까운 색. 어려움에서 오답으로 끼워 넣는다.
  ///
  /// 서로를 가리킨다(`a.neighbor.neighbor == a`). 어긋나면 "정답의
  /// 이웃"과 "이웃의 정답"이 달라져 난이도가 색마다 들쭉날쭉해진다.
  ColorName get neighbor => switch (this) {
        ColorName.red => ColorName.pink,
        ColorName.pink => ColorName.red,
        ColorName.orange => ColorName.yellow,
        ColorName.yellow => ColorName.orange,
        ColorName.green => ColorName.lime,
        ColorName.lime => ColorName.green,
        ColorName.blue => ColorName.sky,
        ColorName.sky => ColorName.blue,
        ColorName.purple => ColorName.lavender,
        ColorName.lavender => ColorName.purple,
      };
}
