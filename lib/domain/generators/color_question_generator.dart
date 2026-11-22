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
/// | | 글자 색 | 보기에 반드시 들어가는 것 |
/// |---|---|---|
/// | 쉬움 | 낱말과 같음 | 정답 |
/// | 보통 | 낱말과 다름 | 정답 · 글자 색 |
/// | 어려움 | 낱말과 다름 | 정답 · 글자 색 · 정답의 이웃 색 |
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

  @override
  ColorQuestion next() {
    // 섞어 놓고 앞에서 떼어 쓴다. 그래서 한 문제 안에 같은 색이 두 번
    // 들어가지 않는다 — 같은 색 동그라미가 둘이면 정답이 둘이 된다.
    final pool = List<ColorName>.of(ColorName.values)..shuffle(_random);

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
