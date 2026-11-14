/// 문제 유형. 라우트 파라미터로도 쓰이므로 [name]이 URL에 그대로 들어간다.
enum QuizType {
  clock('시계 읽기'),
  arithmetic('덧셈과 뺄셈'),
  memory('순서 기억하기');

  const QuizType(this.label);

  /// 화면에 보이는 한글 이름.
  final String label;
}
