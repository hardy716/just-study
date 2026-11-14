import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/generators/question_generator.dart';
import 'package:just_study/domain/models/answer.dart';
import 'package:just_study/domain/models/question.dart';
import 'package:just_study/ui/quiz/view_models/quiz_viewmodel.dart';

/// 늘 같은 문제를 내는 생성기. 3시 5분이다.
class _FixedClockGenerator implements QuestionGenerator {
  int calls = 0;

  @override
  Question next() {
    calls++;
    return const ClockQuestion(hour24: 15, minute: 5);
  }
}

const _right = ClockAnswer(hour: 15, minute: 5);
const _wrong = ClockAnswer(hour: 3, minute: 30);

QuizViewModel _viewModel({int total = 3, DateTime Function()? now}) =>
    QuizViewModel(
      generator: _FixedClockGenerator(),
      totalQuestions: total,
      now: now,
    );

void main() {
  test('시작하면 1번 문제가 준비돼 있다', () {
    final vm = _viewModel();

    expect(vm.questionNumber, 1);
    expect(vm.current, isA<ClockQuestion>());
    expect(vm.finished, isFalse);
    expect(vm.justWrong, isFalse);
    expect(vm.hintVisible, isFalse);
  });

  test('정답이면 다음 문제로 넘어간다', () {
    final vm = _viewModel();
    vm.submit(_right);

    expect(vm.questionNumber, 2);
    expect(vm.justWrong, isFalse);
  });

  test('오답이면 같은 문제에 머물고 틀린 횟수가 는다', () {
    final vm = _viewModel();
    vm.submit(_wrong);

    expect(vm.questionNumber, 1);
    expect(vm.justWrong, isTrue);
    expect(vm.wrongAttempts, 1);
  });

  test('오답 뒤 정답이면 넘어가고 justWrong이 풀린다', () {
    final vm = _viewModel();
    vm.submit(_wrong);
    vm.submit(_right);

    expect(vm.questionNumber, 2);
    expect(vm.justWrong, isFalse);
    expect(vm.wrongAttempts, 1);
  });

  test('힌트는 보이기 전까지 숨어 있고, 다음 문제에서 다시 숨는다', () {
    final vm = _viewModel();

    vm.submit(_wrong);
    vm.showHint();
    expect(vm.hintVisible, isTrue);

    vm.submit(_right);
    expect(vm.hintVisible, isFalse);
  });

  test('마지막 문제를 맞히면 끝난다', () {
    final vm = _viewModel(total: 3);

    vm.submit(_right);
    vm.submit(_right);
    vm.submit(_right);

    expect(vm.finished, isTrue);
    expect(vm.questionNumber, 3);
  });

  test('끝난 뒤의 제출은 무시된다', () {
    final vm = _viewModel(total: 1);

    vm.submit(_right);
    vm.submit(_wrong);

    expect(vm.wrongAttempts, 0);
  });

  test('경과 시간은 끝난 시점에 멈춘다', () {
    var clock = DateTime(2026, 11, 15, 9);
    final vm = _viewModel(total: 1, now: () => clock);

    clock = clock.add(const Duration(seconds: 30));
    vm.submit(_right);
    clock = clock.add(const Duration(minutes: 5));

    expect(vm.elapsed, const Duration(seconds: 30));
  });

  test('상태가 바뀌면 리스너에게 알린다', () {
    final vm = _viewModel();
    var notified = 0;
    vm.addListener(() => notified++);

    vm.submit(_wrong);
    vm.showHint();
    vm.submit(_right);

    expect(notified, 3);
  });
}
