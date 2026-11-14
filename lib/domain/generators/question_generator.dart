import '../models/question.dart';

/// 문제를 하나씩 내놓는다.
///
/// 생성기가 인터페이스인 이유는 둘이다. 하나는 유형별 구현을 같은 자리에
/// 끼우기 위해서고, 다른 하나는 ViewModel 테스트에서 정해진 문제만 내는
/// 가짜를 끼우기 위해서다.
abstract interface class QuestionGenerator {
  /// 다음 문제. 매 호출이 새 문제를 낸다 — 같은 문제가 연달아 나올 수는 있다.
  Question next();
}
