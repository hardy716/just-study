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
      // 같은 문제 클래스를 쓰지만 판정이 갈린다 — 순서 기억하기는 순서까지,
      // 단어 기억하기는 단어만 본다.
      (MemoryQuestion q, SequenceAnswer a) => q.ordered
          ? _sameSequence(q.words, a.words)
          : _sameWords(q.words, a.words),
      // 보기를 고르는 것은 덧셈과 뺄셈과 같다. 다른 것은 무엇이 정답
      // 자리인가뿐이고, 그건 문제가 안다.
      (ColorQuestion q, ChoiceAnswer a) => q.answerIndex == a.index,
      _ => false,
    };

bool _sameSequence(List<String> expected, List<String> actual) {
  if (expected.length != actual.length) return false;
  for (var i = 0; i < expected.length; i++) {
    if (expected[i] != actual[i]) return false;
  }
  return true;
}

/// 순서를 보지 않고 **같은 단어가 다 나왔는지만** 본다.
///
/// 길이만 맞으면 통과시키지 않는다 — 같은 단어를 두 번 고른 답은 개수가
/// 맞아도 오답이다. 화면이 중복 선택을 막고 있지만 채점이 거기에 기대면,
/// 화면을 고치는 순간 채점이 조용히 틀린다.
bool _sameWords(List<String> expected, List<String> actual) {
  if (expected.length != actual.length) return false;

  // 다중집합으로 센다. 한쪽에만 중복이 있어도 걸러지고, 중복 거부가
  // 특수 처리가 아니라 계약에서 따라 나온다.
  final remaining = List<String>.of(expected);
  for (final word in actual) {
    if (!remaining.remove(word)) return false;
  }

  return true;
}
