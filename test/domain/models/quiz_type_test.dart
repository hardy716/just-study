import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/models/quiz_type.dart';

void main() {
  test('유형이 네 가지다', () {
    expect(QuizType.values, hasLength(4));
  });

  test('단어 기억하기가 있다', () {
    expect(QuizType.word.label, '단어 기억하기');
    // name이 주소에 그대로 들어간다 — /quiz/word
    expect(QuizType.word.name, 'word');
  });

  test('name이 서로 다르다 — 주소를 가른다', () {
    expect(QuizType.values.map((t) => t.name).toSet(), hasLength(4));
  });

  test('한글 이름이 서로 다르다 — 홈의 버튼 글자가 된다', () {
    // 겹치면 홈에서 어느 버튼인지 구별할 수 없고, 화면 테스트의
    // find.text도 둘을 집는다.
    expect(QuizType.values.map((t) => t.label).toSet(), hasLength(4));
  });
}
