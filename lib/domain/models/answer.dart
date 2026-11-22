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

/// 고른 순서를 그대로 담은 답.
///
/// 순서를 채점에 쓸지는 **문제가 정한다**(`MemoryQuestion.ordered`) —
/// 화면은 사람이 누른 순서를 버리지 않고 올리고, 버릴지 말지는 채점의
/// 일이다. 그래서 '단어 기억하기'도 이 답을 쓴다.
final class SequenceAnswer extends Answer {
  const SequenceAnswer(this.words);

  final List<String> words;
}
