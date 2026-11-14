/// 사용자가 낸 답. [Question]과 짝이 맞아야 채점된다 —
/// 짝이 어긋나면 `isCorrect`가 false를 준다.
sealed class Answer {
  const Answer();
}

final class ClockAnswer extends Answer {
  const ClockAnswer({required this.hour, required this.minute});

  final int hour;
  final int minute;
}

/// 보기 하나를 고른 답. [index]는 `ArithmeticQuestion.choices`의 위치다.
final class ChoiceAnswer extends Answer {
  const ChoiceAnswer(this.index);

  final int index;
}

/// 순서가 있는 답. 길이와 순서가 모두 맞아야 정답이다.
final class SequenceAnswer extends Answer {
  const SequenceAnswer(this.words);

  final List<String> words;
}
