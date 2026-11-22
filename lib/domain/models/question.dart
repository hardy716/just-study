import 'color_name.dart';

/// 한 문제. 자기 정답을 안다. 채점은 `grading/grade.dart`가 한다 —
/// 모델이 채점까지 하면 유형을 추가할 때마다 모델을 열어야 한다.
sealed class Question {
  const Question();
}

/// 아날로그 시계를 읽는 문제. [minute]은 5의 배수만 들어온다.
///
/// 시각을 24시간제([hour24])로 들고 있다. 시계 그림은 12시간제이므로
/// 오전인지 오후인지는 그림만 봐서는 알 수 없다 — 화면이 [isAfternoon]을
/// 따로 보여주고, 답은 24시간제로 받는다. 그렇게 하지 않으면 모든 문제가
/// 암묵적으로 오전이 되어 하루의 절반이 과제에서 빠진다.
final class ClockQuestion extends Question {
  const ClockQuestion({
    required this.hour24,
    required this.minute,
    this.showMeridiem = true,
  });

  /// 1..23. 0시(자정)는 내지 않는다 — "0시"라고 적게 하면 혼란스럽다.
  ///
  /// [showMeridiem]이 false면 1..12만 들어온다. 그때는 이 값이 곧 시계에
  /// 보이는 숫자이고, 답도 그대로 받는다.
  final int hour24;

  /// 분. 쉬움·보통은 5의 배수, 어려움은 1분 단위다.
  final int minute;

  /// 오전·오후를 보여주고 답을 24시간제로 받는가.
  ///
  /// 쉬움에서는 false다 — 시계에 보이는 숫자를 그대로 적으면 되고,
  /// 12를 더하는 변환 단계가 사라진다. 힌트도 이 값을 보고 갈린다.
  final bool showMeridiem;

  /// 시계 문자판에서 짧은바늘이 가리키는 숫자. 1..12
  int get displayHour => hour24 % 12 == 0 ? 12 : hour24 % 12;

  /// '오후'로 표시해야 하는지.
  ///
  /// [showMeridiem]이 false면 늘 false다 — 쉬움에는 오전·오후 개념이
  /// 아예 없고, 12시 문제가 "오후 12시"로 보이면 없앴던 변환이 되살아난다.
  /// 화면과 힌트는 이 값 하나만 보면 된다.
  bool get isAfternoon => showMeridiem && hour24 >= 12;

  @override
  bool operator ==(Object other) =>
      other is ClockQuestion &&
      other.hour24 == hour24 &&
      other.minute == minute &&
      other.showMeridiem == showMeridiem;

  @override
  int get hashCode => Object.hash(hour24, minute, showMeridiem);

  @override
  String toString() => 'ClockQuestion($hour24:$minute)';
}

/// 두 자리 ± 두 자리 5지선다.
///
/// [choices]는 오름차순이다. 정답 위치를 무작위로 섞지 않는 이유는
/// 읽는 사람 때문이다 — 숫자가 뒤섞여 있으면 고르기 전에 훑는 부담이
/// 생긴다. 오름차순이어도 정답의 위치는 값에 따라 자연히 흩어진다.
final class ArithmeticQuestion extends Question {
  const ArithmeticQuestion({
    required this.left,
    required this.right,
    required this.isAddition,
    required this.choices,
    required this.answerIndex,
  });

  final int left;
  final int right;
  final bool isAddition;

  /// 보기 5개. 오름차순.
  final List<int> choices;

  /// [choices]에서 정답의 위치. 0..4
  final int answerIndex;

  int get answer => isAddition ? left + right : left - right;

  String get expression => '$left ${isAddition ? '+' : '-'} $right';

  @override
  String toString() => 'ArithmeticQuestion($expression = $answer)';
}

/// 단어를 보여준 뒤 보기에서 고르게 하는 문제.
///
/// 두 과제가 이 하나를 공유한다 — [ordered]가 true면 '순서 기억하기',
/// false면 '단어 기억하기'다. 클래스를 둘로 쪼개지 않은 이유는
/// [ClockQuestion.showMeridiem]과 같다: 노출 시간, 보기 구성, 오답 개수가
/// 전부 같고 **판정 하나만** 다르다. 쪼개면 생성기·화면·보기 구성이 두 벌이
/// 되고, 둘을 같이 고치는 것을 잊는 날이 온다.
///
/// **[ClockQuestion]과 달리 `==`를 재정의하지 않는다.** 노출 타이머를 다시
/// 시작시키는 판단이 전부 **인스턴스 같음**에 걸려 있다 — `quiz_body.dart`의
/// Key(`identityHashCode`)와 `memory_body.dart`의 `didUpdateWidget`
/// (`identical`). 셋이 다 값 비교로 바뀌어야 사고가 나므로 한 번에
/// 무너지지는 않지만, 마지막 한 걸음이 아무것도 안 바꾸는 "정리"처럼
/// 보인다는 것이 문제다. 무너지면 단어가 우연히 겹친 다음 문제에서 노출이
/// 건너뛰어지고, 안 보여준 단어를 맞히라고 하게 된다. 아무 오류도 나지
/// 않는다 — `grade_test.dart`의 '값으로 같아지지 않는다'가 이 클래스를,
/// `memory_body_test.dart`의 '단어가 같은 다음 문제'가 화면 쪽을 못 박는다.
final class MemoryQuestion extends Question {
  const MemoryQuestion({
    required this.words,
    required this.options,
    this.ordered = true,
    this.exposure = const Duration(seconds: 10),
  });

  /// 외워야 할 단어. 난이도에 따라 3·5·7개다.
  ///
  /// [ordered]가 true면 **이 순서가 정답이다.** false면 순서는 보지 않고
  /// 같은 단어가 다 나왔는지만 본다.
  ///
  /// **서로 달라야 한다.** 같은 단어가 두 번 들어가면 그 문제는 풀 수
  /// 없다 — 화면은 고른 단어를 또 고르지 못하게 막고, 채점은 두 번 고르기를
  /// 요구한다. 오류는 나지 않고 사람만 갇힌다.
  final List<String> words;

  /// 입력 단계에서 뿌릴 보기. [words] 전부와 오답 3개가 섞여 있다.
  final List<String> options;

  /// 순서까지 맞혀야 하는가.
  ///
  /// 기본이 true인 이유는 먼저 있던 과제가 '순서 기억하기'라서다 —
  /// 이 값을 적지 않은 자리는 모두 그 과제를 뜻한다.
  final bool ordered;

  /// 단어를 보여주는 시간.
  ///
  /// 생성기가 아니라 문제가 들고 있다. 화면이 생성기 구현체를 알면 안
  /// 되기 때문이고(아키텍처 테스트가 그것을 본다), 난이도를 조절하게
  /// 되면 이 값이 문제마다 달라질 자리이기 때문이다.
  final Duration exposure;

  @override
  String toString() =>
      'MemoryQuestion(${ordered ? '순서' : '단어'}: ${words.join(',')})';
}

/// 낱말이 말하는 색과 글자에 칠해진 색이 어긋나는 문제.
///
/// 고르는 것은 **[word]** 다. [ink]는 방해 요소일 뿐이고, 그 어긋남이
/// 이 과제의 전부다 — 읽은 것과 본 것이 다를 때 읽은 쪽을 붙잡는 일.
///
/// 색이 아니라 색 **이름**을 든다. 이 계층은 순수 Dart다.
final class ColorQuestion extends Question {
  const ColorQuestion({
    required this.word,
    required this.ink,
    required this.choices,
  });

  /// 글자로 적히는 낱말. **이것이 정답이다.**
  final ColorName word;

  /// 글자에 칠해지는 색.
  ///
  /// 쉬움에서는 [word]와 같다 — 방해가 없다. 보통·어려움에서는 다르고,
  /// 보기에도 끼어 있어 고를 때 한 번 더 걸리게 한다.
  final ColorName ink;

  /// 보기 다섯. [word]가 반드시 들어 있다.
  ///
  /// 덧셈과 뺄셈은 보기를 오름차순으로 두지만 여기는 섞는다. 색에는
  /// 자연스러운 순서가 없어서, 고정 순서를 두면 "늘 세 번째가 정답"
  /// 같은 자리 외우기가 생긴다.
  final List<ColorName> choices;

  /// [choices]에서 정답의 자리.
  ///
  /// 따로 들지 않고 찾는다 — 들고 있으면 [choices]와 어긋날 수 있고,
  /// 어긋나면 맞는 답이 오답이 된다.
  int get answerIndex => choices.indexOf(word);

  /// 낱말과 글자 색이 같은가. 쉬움만 true다.
  bool get isCongruent => word == ink;

  @override
  String toString() =>
      'ColorQuestion(${word.label} 낱말 / ${ink.label} 글자)';
}
