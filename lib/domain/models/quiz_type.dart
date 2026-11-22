/// 문제 유형. 라우트 파라미터로도 쓰이므로 [name]이 URL에 그대로 들어간다.
///
/// 선언 순서가 홈의 버튼 순서다. 기억 과제 둘을 붙여 둔 이유는 매일 같은
/// 자리를 누르는 사람 때문이다 — 비슷한 것이 떨어져 있으면 고를 때마다
/// 넷을 다시 읽는다.
enum QuizType {
  clock('시계 읽기'),
  arithmetic('덧셈과 뺄셈'),
  memory('순서 기억하기'),
  word('단어 기억하기');

  const QuizType(this.label);

  /// 화면에 보이는 한글 이름.
  final String label;
}
