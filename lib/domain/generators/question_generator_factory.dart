import 'dart:math';

import '../models/difficulty.dart';
import '../models/quiz_type.dart';
import 'arithmetic_question_generator.dart';
import 'clock_question_generator.dart';
import 'color_question_generator.dart';
import 'memory_question_generator.dart';
import 'question_generator.dart';

/// 유형과 난이도에 맞는 [QuestionGenerator]를 만든다.
///
/// 최상위 함수가 아니라 클래스인 이유는 배선 때문이다.
/// `config/dependencies.dart`가 이것을 provider로 올리고 라우터가
/// `context.read`로 받는다 — 그 덕에 구현체 이름(`ClockQuestionGenerator`
/// 등)을 적는 파일이 이 하나로 남는다.
///
/// [random]은 테스트가 시드를 고정할 때만 넘긴다. 운영 코드는
/// `const QuestionGeneratorFactory()`를 쓴다.
class QuestionGeneratorFactory {
  const QuestionGeneratorFactory({Random? random}) : _random = random;

  final Random? _random;

  QuestionGenerator create(
    QuizType type, {
    Difficulty difficulty = Difficulty.normal,
  }) =>
      switch (type) {
        QuizType.clock => ClockQuestionGenerator(
            difficulty: difficulty,
            random: _random,
          ),
        QuizType.arithmetic => ArithmeticQuestionGenerator(
            difficulty: difficulty,
            random: _random,
          ),
        QuizType.memory => MemoryQuestionGenerator(
            difficulty: difficulty,
            random: _random,
          ),

        // 같은 생성기다. 순서를 묻지 않는다는 것만 다르다.
        QuizType.word => MemoryQuestionGenerator(
            difficulty: difficulty,
            ordered: false,
            random: _random,
          ),

        QuizType.color => ColorQuestionGenerator(
            difficulty: difficulty,
            random: _random,
          ),
      };
}
