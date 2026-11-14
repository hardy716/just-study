import 'dart:math';

import '../models/difficulty.dart';
import '../models/question.dart';
import 'question_generator.dart';
import 'word_bank.dart';

/// 단어를 외워 순서대로 고르는 문제.
///
/// 난이도는 **개수로만** 올린다(3 → 5 → 7). 노출 시간은 10초로 고정이다 —
/// 시간까지 줄이면 기억이 아니라 읽는 속도를 재게 된다.
class MemoryQuestionGenerator implements QuestionGenerator {
  MemoryQuestionGenerator({
    this.difficulty = Difficulty.normal,
    Random? random,
    List<String>? words,
  })  : _random = random ?? Random(),
        _bank = words ?? koreanNouns;

  final Difficulty difficulty;
  final Random _random;
  final List<String> _bank;

  /// 노출 시간. 난이도와 무관하게 같다.
  static const exposure = Duration(seconds: 10);

  /// 보기에 섞는 오답 수.
  ///
  /// 오답이 있어야 "순서만 맞히면 되는" 과제가 아니게 된다. 보기가 정답
  /// 개수와 같으면 전부 쓰게 되어 있어 단어 자체는 떠올리지 않아도 된다.
  static const _distractorCount = 3;

  int get _wordCount => switch (difficulty) {
        Difficulty.easy => 3,
        Difficulty.normal => 5,
        Difficulty.hard => 7,
      };

  @override
  MemoryQuestion next() {
    final pool = List<String>.of(_bank)..shuffle(_random);

    // 앞 _wordCount개가 정답, 그 뒤가 오답이다. options를 다시 섞어
    // 보기 순서가 정답 순서를 흘리지 않게 한다.
    final words = pool.take(_wordCount).toList();
    final options = pool.take(_wordCount + _distractorCount).toList()
      ..shuffle(_random);

    return MemoryQuestion(
      words: words,
      options: options,
      exposure: exposure,
    );
  }
}
