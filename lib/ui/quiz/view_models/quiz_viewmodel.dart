import 'package:flutter/foundation.dart';

import '../../../domain/generators/question_generator.dart';
import '../../../domain/grading/grade.dart';
import '../../../domain/models/answer.dart';
import '../../../domain/models/question.dart';

/// 한 세션의 진행 상태.
///
/// 틀리면 넘어가지 않는다 — 다음 문제는 맞혀야 나온다. 그래서 "몇 개
/// 맞혔나"는 늘 전체 문항 수와 같고, 대신 [wrongAttempts]가 실제 난이도를
/// 말한다. 기록을 남기게 되면 이 값과 [elapsed]가 그 재료다.
class QuizViewModel extends ChangeNotifier {
  QuizViewModel({
    required QuestionGenerator generator,
    this.totalQuestions = 10,
    DateTime Function()? now,
  })  : _generator = generator,
        _now = now ?? DateTime.now {
    _current = _generator.next();
    _startedAt = _now();
  }

  final QuestionGenerator _generator;
  final DateTime Function() _now;

  /// 한 세션의 문항 수.
  final int totalQuestions;

  late Question _current;
  late final DateTime _startedAt;
  DateTime? _finishedAt;

  int _index = 0;
  int _wrongAttempts = 0;
  bool _justWrong = false;
  bool _hintVisible = false;
  Answer? _lastWrongAnswer;

  /// 지금 풀고 있는 문제.
  Question get current => _current;

  /// 1부터 센 문제 번호. 화면에 "3 / 10"으로 쓴다.
  int get questionNumber =>
      _index + 1 > totalQuestions ? totalQuestions : _index + 1;

  /// 직전 제출이 틀렸는지. 힌트 버튼과 오답 표시가 이 값을 본다.
  bool get justWrong => _justWrong;

  /// 이 문제에서 마지막으로 낸 틀린 답.
  ///
  /// 힌트가 쓴다 — 시를 틀린 사람과 분을 틀린 사람에게 할 말이 다르다.
  /// 문제가 바뀌면 비운다.
  Answer? get lastWrongAnswer => _lastWrongAnswer;

  /// 힌트를 펼쳤는지. 문제가 바뀌면 다시 닫힌다.
  bool get hintVisible => _hintVisible;

  /// 세션이 끝났는지.
  bool get finished => _finishedAt != null;

  /// 세션 동안 틀린 횟수의 합.
  int get wrongAttempts => _wrongAttempts;

  /// 시작부터 지금까지. 끝난 뒤에는 끝난 시점에서 멈춘다 —
  /// 결과 화면의 숫자가 계속 올라가면 기록이 아니다.
  Duration get elapsed => (_finishedAt ?? _now()).difference(_startedAt);

  /// 답을 낸다. 맞으면 다음 문제, 틀리면 제자리.
  void submit(Answer answer) {
    if (finished) return;

    if (isCorrect(_current, answer)) {
      _justWrong = false;
      _hintVisible = false;
      _lastWrongAnswer = null;
      _index++;

      if (_index >= totalQuestions) {
        _finishedAt = _now();
      } else {
        _current = _generator.next();
      }
    } else {
      _justWrong = true;
      _wrongAttempts++;
      _lastWrongAnswer = answer;
    }

    notifyListeners();
  }

  /// 힌트를 펼친다. 틀린 뒤에만 화면이 이 버튼을 보여준다.
  void showHint() {
    if (_hintVisible) return;

    _hintVisible = true;
    notifyListeners();
  }
}
