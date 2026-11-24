import 'package:material_ui/material_ui.dart';

import '../../../domain/models/answer.dart';
import '../../../domain/models/question.dart';
import '../../core/themes/theme.dart';
import '../../core/ui/press_feedback.dart';

/// 식 하나와 보기 다섯.
///
/// 고르는 즉시 제출한다. 확인 버튼을 한 번 더 누르게 하면 "골랐는데 왜
/// 안 넘어가지"를 겪는다 — 보기가 곧 답인 문제에 확인 단계는 군더더기다.
class ArithmeticChoices extends StatelessWidget {
  const ArithmeticChoices({
    super.key,
    required this.question,
    required this.onSubmit,
  });

  final ArithmeticQuestion question;
  final ValueChanged<Answer> onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${question.expression} = ?',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: AppTheme.fontDisplay, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppTheme.gapXl),
        for (var i = 0; i < question.choices.length; i++) ...[
          PressFeedback(
            child: OutlinedButton(
              onPressed: () => onSubmit(ChoiceAnswer(i)),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(AppTheme.minTapHeight),
              ),
              child: Text(
                '${question.choices[i]}',
                style: const TextStyle(fontSize: AppTheme.fontTitle),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.gapMd),
        ],
      ],
    );
  }
}
