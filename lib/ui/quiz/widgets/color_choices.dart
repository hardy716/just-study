import 'package:material_ui/material_ui.dart';

import '../../../domain/models/answer.dart';
import '../../../domain/models/question.dart';
import '../../core/themes/quiz_color.dart';
import '../../core/themes/theme.dart';

// `color_name.dart`는 import하지 않는다. 이 파일은 `ColorName`을 이름으로
// 부르지 않고 `question.word`·`question.choices[i]`로만 다루므로, 넣으면
// unused_import 경고가 나서 `flutter analyze`가 빨개진다.

/// 낱말 하나와 색 동그라미 다섯.
///
/// 고르는 즉시 제출한다 — `ArithmeticChoices`와 같다. 보기가 곧 답인
/// 문제에 확인 단계를 한 번 더 두면 "골랐는데 왜 안 넘어가지"를 겪는다.
///
/// 낱말을 크게(56px) 두는 이유는 이 과제가 **읽기와 보기가 싸우는** 것이기
/// 때문이다. 작게 두면 읽기 전에 색이 먼저 들어와 싸움 자체가 일어나지
/// 않는다.
class ColorChoices extends StatelessWidget {
  const ColorChoices({
    super.key,
    required this.question,
    required this.onSubmit,
  });

  final ColorQuestion question;
  final ValueChanged<Answer> onSubmit;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    return Column(
      children: [
        // 다른 네 과제에 모두 있는 지시문이 여기만 빠져 있었다. 낱말 하나와
        // 동그라미 다섯만 보고는 글자를 고르라는 건지 색을 고르라는 건지
        // 알 수 없다. 낱말보다 **위**에 둔다 — 읽고 나서 무엇을 하라는지
        // 찾게 되면 순서가 뒤집힌다.
        Text(
          '글자가 뜻하는 색을 골라 주세요',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: AppTheme.gapLg),
        Text(
          question.word.label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: AppTheme.fontDisplay,
            fontWeight: FontWeight.w700,
            color: quizColorOf(question.ink, brightness),
          ),
        ),
        const SizedBox(height: AppTheme.gapXl),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < question.choices.length; i++)
              _Swatch(
                key: ValueKey('swatch-$i'),
                color: quizColorOf(question.choices[i], brightness),
                position: i + 1,
                onTap: () => onSubmit(ChoiceAnswer(i)),
              ),
          ],
        ),
      ],
    );
  }
}

/// 색 동그라미 하나.
///
/// 테두리를 두르는 이유는 밝은 색 때문이다. 라이트 테마의 연두나 다크
/// 테마의 하늘처럼 배경에 가까운 색은 테두리가 없으면 동그라미가 어디
/// 있는지 보이지 않는다. 채운 색이 내용이고, 테두리는 그 내용이 놓인
/// 자리를 알려 준다.
///
/// **고름·정답 표시를 색으로 하지 마라.** 테마의 의미색이 팔레트와 겹친다 —
/// 라이트의 `colorScheme.error`(`#BA1A1A`)와 팔레트 빨강(`#8E0000`)은 ΔE
/// 13.9뿐이고, 다크의 `primary`(`#A0CAFD`)와 하늘(`#9FDCFF`)은 12.2다. 동그라미에
/// 그런 색을 덧칠하면 빨강 보기가 "틀렸다"로, 하늘 보기가 "골랐다"로 읽힌다.
/// 상태를 알려야 하면 테두리 두께나 모양으로 하라.
///
/// 스크린리더에는 **자리만** 알려 준다('3번 보기'). 색 이름을 읽어 주면
/// 색을 못 보는 사람이 글자만 맞춰 풀 수 있게 되는데, 그건 이 과제가
/// 재려는 것이 아니다 — 색을 보지 않고는 풀 수 없는 과제라는 사실을
/// 숨기지 않는 쪽을 골랐다.
class _Swatch extends StatelessWidget {
  const _Swatch({
    super.key,
    required this.color,
    required this.position,
    required this.onTap,
  });

  final Color color;
  final int position;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$position번 보기',
      child: InkResponse(
        onTap: onTap,
        // 동그라미 반지름과 같게 둔다. 크게 두면 눌렀을 때 번지는 자국이
        // 칠해진 테두리 밖으로 삐져나온다.
        radius: (AppTheme.minTapHeight + 8) / 2,
        child: Container(
          width: AppTheme.minTapHeight + 8,
          height: AppTheme.minTapHeight + 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: Theme.of(context).colorScheme.outline,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }
}
