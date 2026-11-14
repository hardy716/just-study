import '../models/answer.dart';
import '../models/question.dart';

/// [question]에 대한 [answer]가 정답인지.
///
/// 종류가 어긋난 조합(시계 문제에 보기 답)은 false다. 던지지 않는 이유는
/// 호출부가 ViewModel 하나뿐이고, 거기서 예외를 받아봐야 할 일이 없기
/// 때문이다 — 어긋난 조합은 화면 코드의 버그이고 테스트가 잡는다.
bool isCorrect(Question question, Answer answer) =>
    switch ((question, answer)) {
      // 24시간제로 비교한다 — 오후 3시에 "3"이라고 쓰면 오답이다.
      (ClockQuestion q, ClockAnswer a) =>
        q.hour24 == a.hour && q.minute == a.minute,
      (ArithmeticQuestion q, ChoiceAnswer a) => q.answerIndex == a.index,
      (MemoryQuestion q, SequenceAnswer a) => _sameSequence(q.words, a.words),
      _ => false,
    };

bool _sameSequence(List<String> expected, List<String> actual) {
  if (expected.length != actual.length) return false;
  for (var i = 0; i < expected.length; i++) {
    if (expected[i] != actual[i]) return false;
  }
  return true;
}
