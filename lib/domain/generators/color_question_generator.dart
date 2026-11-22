import 'dart:math';

import '../models/color_name.dart';
import '../models/difficulty.dart';
import '../models/question.dart';
import 'question_generator.dart';

/// 낱말이 말하는 색과 글자 색이 어긋나는 문제.
///
/// 난이도는 **방해의 종류**로 올린다. 보기 개수는 세 단계가 모두 다섯이다 —
/// 개수를 함께 올리면 무엇이 어려워졌는지가 섞인다.
///
/// | | 쓰는 색 | 글자 색 | 보기에 반드시 들어가는 것 |
/// |---|---|---|---|
/// | 쉬움 | 짙은 다섯 | 낱말과 같음 | 정답 |
/// | 보통 | 짙은 다섯 | 낱말과 다름 | 정답 · 글자 색 |
/// | 어려움 | 열 색 전부 | 낱말과 다름 | 정답 · 글자 색 · 정답의 이웃 색 |
///
/// 쓰는 색까지 가른 것이 난이도를 실제로 둘로 만든다. 세 단계가 모두 열
/// 색을 쓰던 때는 보통 문제의 44.7%에 이웃 쌍이 우연히 들어가, 보통이
/// 절반쯤 어려움이었다. [_plainColors]를 보라.
///
/// 쉬움에 방해를 아예 두지 않는 것은 이 저장소의 "과제는 그대로, 조건만"
/// 원칙에서 한 걸음 벗어난다. 그래도 그렇게 둔 이유는, 읽기와 보기가 싸우는
/// 과제를 처음 만나는 사람에게 규칙부터 익힐 자리가 필요해서다 — 쉬움에서
/// 배우는 것은 "낱말을 고른다"는 규칙이고, 그 규칙은 세 단계가 같다.
class ColorQuestionGenerator implements QuestionGenerator {
  ColorQuestionGenerator({
    this.difficulty = Difficulty.normal,
    Random? random,
  }) : _random = random ?? Random();

  final Difficulty difficulty;
  final Random _random;

  /// 보기 개수. 세 난이도가 같다.
  static const choiceCount = 5;

  /// 쉬움·보통이 쓰는 색. 다섯 쌍에서 **짙은 쪽만** 골랐다.
  ///
  /// 한쪽씩만 두면 이웃 쌍이 **구조적으로** 함께 나올 수 없다 — 우연히도
  /// 불가능하다. 보기끼리 헷갈리는 일은 어려움에서만 일어난다.
  ///
  /// 이것이 없을 때 보통 문제의 **44.7%**가 이웃 쌍을 품고 있었다. 열 색
  /// 전체에서 채우다 보니 초록 옆에 연두가, 보라 옆에 연보라가 저절로
  /// 끼어든 것이다. 난이도가 둘이 아니라 하나 반이었다.
  ///
  /// 밝은 쪽이 아니라 짙은 쪽을 남긴 이유는 라이트 테마다. 밝은 쪽을
  /// 남기면 가장 탁한 노랑(`#9A7D00`)이 쉬움·보통 **모든** 문제에 들어간다.
  /// 대신 노랑과 분홍은 어려움에서만 나온다.
  static const _plainColors = <ColorName>[
    ColorName.red,
    ColorName.orange,
    ColorName.green,
    ColorName.blue,
    ColorName.purple,
  ];

  @override
  ColorQuestion next() {
    // 섞어 놓고 앞에서 떼어 쓴다. 그래서 한 문제 안에 같은 색이 두 번
    // 들어가지 않는다 — 같은 색 동그라미가 둘이면 정답이 둘이 된다.
    //
    // 어려움만 열 색을 다 쓴다. 쉬움·보통은 [_plainColors] 다섯뿐이라
    // 보기가 늘 그 다섯이 되는데, 그래도 된다 — 자리는 매번 섞이고,
    // 이 두 단계가 재는 것은 색을 가리는 눈이 아니라 읽기와 보기의 싸움이다.
    final source =
        difficulty == Difficulty.hard ? ColorName.values : _plainColors;
    final pool = List<ColorName>.of(source)..shuffle(_random);

    final word = pool.first;
    final ink = difficulty == Difficulty.easy
        ? word
        : pool.firstWhere((c) => c != word);

    // 반드시 들어가야 하는 것부터 넣고, 모자라는 자리를 섞인 순서대로
    // 채운다. 쉬움에서는 ink가 곧 word라 집합이 하나로 줄어든다.
    final choices = <ColorName>{word, ink};
    if (difficulty == Difficulty.hard) choices.add(word.neighbor);

    for (final c in pool) {
      if (choices.length == choiceCount) break;
      choices.add(c);
    }

    return ColorQuestion(
      word: word,
      ink: ink,
      // 다시 섞는다. 넣은 순서를 그대로 두면 정답이 늘 앞자리에 선다.
      choices: choices.toList()..shuffle(_random),
    );
  }
}
