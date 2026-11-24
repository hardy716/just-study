import 'package:material_ui/material_ui.dart';

import '../../../domain/grading/hint.dart';
import '../../../domain/models/question.dart';
import '../../core/themes/theme.dart';
import '../view_models/quiz_viewmodel.dart';
import 'arithmetic_choices.dart';
import 'clock_answer_form.dart';
import 'color_choices.dart';
import 'memory_body.dart';
import 'result_view.dart';

/// 세션 본문.
///
/// ViewModel을 [ListenableBuilder]로 듣는다 — `context.watch`가 아니다.
/// provider에 올라가는 것은 전역 의존성뿐이고, 화면 ViewModel은 라우터가
/// 만들어 생성자로 내려보낸다(kanban-board의 `BoardListSection`과 같은 모양).
class QuizBody extends StatelessWidget {
  const QuizBody({
    super.key,
    required this.viewModel,
    required this.onHome,
  });

  final QuizViewModel viewModel;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        if (viewModel.finished) {
          return ResultView(
            total: viewModel.totalQuestions,
            elapsed: viewModel.elapsed,
            wrongAttempts: viewModel.wrongAttempts,
            onHome: onHome,
          );
        }

        return _Question(viewModel: viewModel);
      },
    );
  }
}

class _Question extends StatelessWidget {
  const _Question({required this.viewModel});

  final QuizViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final question = viewModel.current;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${viewModel.questionNumber} / ${viewModel.totalQuestions}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppTheme.gapSm),
        LinearProgressIndicator(
          value: (viewModel.questionNumber - 1) / viewModel.totalQuestions,
          minHeight: 8,
        ),
        const SizedBox(height: AppTheme.gapLg),

        // key에 문제를 넣는다. 문제가 바뀌면 입력 위젯의 State가 새로
        // 만들어져 앞 문제의 입력이 남지 않는다.
        switch (question) {
          ClockQuestion q => ClockAnswerForm(
              key: ValueKey(q),
              question: q,
              onSubmit: viewModel.submit,
            ),
          ArithmeticQuestion q => ArithmeticChoices(
              key: ValueKey(q),
              question: q,
              onSubmit: viewModel.submit,
            ),
          // MemoryQuestion만 Key를 identityHashCode로 만든다. 지금은
          // `==`를 재정의하지 않아 `ValueKey(q)`도 같은 뜻이지만, 누군가
          // 값 비교를 넣는 날 그 한 줄이 조용히 뜻을 바꾼다 — 단어가 우연히
          // 같은 다음 문제가 "같은 문제"로 보여 노출 타이머가 다시 시작되지
          // 않고, 안 보여준 단어를 맞히라고 하게 된다. 여기서 인스턴스
          // 같음을 못 박아 그 날을 막는다.
          MemoryQuestion q => MemoryBody(
              key: ValueKey(identityHashCode(q)),
              question: q,
              onSubmit: viewModel.submit,
            ),
          ColorQuestion q => ColorChoices(
              key: ValueKey(q),
              question: q,
              onSubmit: viewModel.submit,
            ),
        },

        if (viewModel.justWrong) ...[
          const SizedBox(height: AppTheme.gapLg),
          Text(
            '다시 한 번 해보세요',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppTheme.fontBody,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
          const SizedBox(height: AppTheme.gapMd),
          if (viewModel.hintVisible)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
              child: Text(
                hintFor(question, viewModel.lastWrongAnswer),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          else
            TextButton(
              onPressed: viewModel.showHint,
              child: const Text('힌트 보기'),
            ),
        ],
      ],
    );
  }
}
