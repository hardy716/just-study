import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/models/quiz_type.dart';
import 'package:just_study/ui/core/themes/quiz_icon.dart';

/// 그림은 과제를 **구분**하라고 붙인 것이다. 둘이 같은 그림을 쓰면
/// 붙인 이유가 사라지는데, 화면만 봐서는 알아채기 어렵다.
void main() {
  test('과제마다 다른 그림을 쓴다', () {
    final icons = {for (final t in QuizType.values) t: quizIconOf(t)};

    expect(icons.values.toSet().length, QuizType.values.length,
        reason: '같은 그림을 두 과제가 나눠 쓰면 구분이 안 된다');
  });

  test('모든 과제에 그림이 있다 (비공허성 가드)', () {
    expect(QuizType.values.length, greaterThan(4));

    for (final type in QuizType.values) {
      expect(quizIconOf(type), isNotNull, reason: '${type.label}에 그림이 없다');
    }
  });
}
