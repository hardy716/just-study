import 'dart:math';

import '../models/difficulty.dart';
import '../models/question.dart';
import 'question_generator.dart';

/// 아날로그 시계 읽기 문제.
///
/// 난이도가 올라가는 축이 둘이다 — 12시간제에서 24시간제로, 그리고 5분
/// 단위에서 1분 단위로. 둘을 한 번에 올리지 않는다: 보통에서 24시간제에
/// 익숙해진 뒤 어려움에서 분침 읽기가 더해진다.
class ClockQuestionGenerator implements QuestionGenerator {
  ClockQuestionGenerator({
    this.difficulty = Difficulty.normal,
    Random? random,
  }) : _random = random ?? Random();

  final Difficulty difficulty;
  final Random _random;

  /// 24시간제로 답을 받는가. 쉬움만 아니다.
  bool get _use24Hour => difficulty != Difficulty.easy;

  /// 분을 1분 단위로 낼지. 어려움만 그렇다.
  ///
  /// 5분 단위를 기본으로 두는 이유는 분침 각도를 정밀하게 읽어야 하는
  /// 과제가 되면 난이도가 과제 자체가 아니라 눈의 정밀도에 좌우되기
  /// 때문이다. 어려움에서만 그 부담을 더한다.
  bool get _minuteByOne => difficulty == Difficulty.hard;

  @override
  ClockQuestion next() => ClockQuestion(
        // 쉬움은 1..12(시계에 보이는 숫자 그대로), 나머지는 1..23.
        // 0시를 빼는 이유는 답을 "0"이라고 적게 되기 때문이다.
        hour24: _use24Hour ? _random.nextInt(23) + 1 : _random.nextInt(12) + 1,
        minute: _minuteByOne ? _random.nextInt(60) : _random.nextInt(12) * 5,
        showMeridiem: _use24Hour,
      );
}
