import 'dart:math';

import '../models/difficulty.dart';
import '../models/question.dart';
import 'question_generator.dart';

/// 덧셈·뺄셈 5지선다.
///
/// 난이도는 자릿수로만 올린다 — 쉬움은 한 자리끼리, 보통은 두 자리에
/// 한 자리, 어려움은 두 자리끼리. 세 자리로 올리지 않는 이유는 그때부터
/// 과제가 암산이 아니라 자릿수 관리가 되기 때문이다.
///
/// 뺄셈에서 음수가 나오지 않게 오른쪽 항을 왼쪽 항에 맞춰 뽑는다. 음수를
/// 허용하면 과제가 자릿수 계산이 아니라 부호 이해가 되어 버린다.
class ArithmeticQuestionGenerator implements QuestionGenerator {
  ArithmeticQuestionGenerator({
    this.difficulty = Difficulty.normal,
    Random? random,
  }) : _random = random ?? Random();

  final Difficulty difficulty;
  final Random _random;

  static const _choiceCount = 5;

  @override
  ArithmeticQuestion next() {
    final isAddition = _random.nextBool();
    final (left, right) = _operands(isAddition);
    final answer = isAddition ? left + right : left - right;
    final choices = _buildChoices(answer);

    return ArithmeticQuestion(
      left: left,
      right: right,
      isAddition: isAddition,
      choices: choices,
      answerIndex: choices.indexOf(answer),
    );
  }

  /// 난이도별 두 항. 뺄셈이면 결과가 0 이상이 되도록 왼쪽을 먼저 정한다.
  (int, int) _operands(bool isAddition) => switch (difficulty) {
        // 한 자리끼리. 뺄셈은 왼쪽이 더 크거나 같게 뽑는다.
        Difficulty.easy => () {
            final left = _random.nextInt(9) + 1; // 1..9
            final right = isAddition
                ? _random.nextInt(9) + 1
                : _random.nextInt(left) + 1; // 1..left
            return (left, right);
          }(),
        // 두 자리 ± 한 자리.
        Difficulty.normal => (
            10 + _random.nextInt(90), // 10..99
            _random.nextInt(9) + 1, // 1..9
          ),
        // 두 자리끼리. 뺄셈은 결과가 최소 10이 되도록 왼쪽을 30 이상으로.
        Difficulty.hard => () {
            if (isAddition) {
              return (10 + _random.nextInt(90), 10 + _random.nextInt(90));
            }
            final left = 30 + _random.nextInt(70); // 30..99
            final right = 10 + _random.nextInt(left - 19); // 10..(left-10)
            return (left, right);
          }(),
      };

  /// 정답 하나와 오답 넷. 오름차순으로 돌려준다.
  ///
  /// 오답을 정답에서 얼마나 떨어뜨릴지는 답의 크기를 따른다 — 한 자리
  /// 문제에 ±10짜리 오답을 섞으면 계산하지 않고도 걸러진다.
  List<int> _buildChoices(int answer) {
    final maxDelta = switch (difficulty) {
      Difficulty.easy => 4,
      Difficulty.normal => 7,
      Difficulty.hard => 10,
    };

    final values = <int>{answer};
    while (values.length < _choiceCount) {
      final delta = _random.nextInt(maxDelta * 2 + 1) - maxDelta;
      if (delta == 0) continue;

      final candidate = answer + delta;
      if (candidate < 0) continue;

      values.add(candidate);
    }

    return values.toList()..sort();
  }
}
