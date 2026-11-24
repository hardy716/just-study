import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/answer.dart';
import '../../../domain/models/question.dart';
import '../../core/themes/theme.dart';
import '../../core/ui/press_feedback.dart';
import 'clock_face.dart';

/// 시계를 보여주고 시·분을 받는다.
///
/// 드롭다운이 아니라 숫자 입력인 이유는 선택지를 펼치는 동작이 한 단계 더
/// 들기 때문이다. 키패드는 기기가 띄운다.
class ClockAnswerForm extends StatefulWidget {
  const ClockAnswerForm({
    super.key,
    required this.question,
    required this.onSubmit,
  });

  final ClockQuestion question;
  final ValueChanged<Answer> onSubmit;

  @override
  State<ClockAnswerForm> createState() => _ClockAnswerFormState();
}

class _ClockAnswerFormState extends State<ClockAnswerForm> {
  final _hour = TextEditingController();
  final _minute = TextEditingController();

  @override
  void didUpdateWidget(ClockAnswerForm old) {
    super.didUpdateWidget(old);
    // 문제가 바뀌면 입력을 비운다 — 앞 문제의 답이 남아 있으면
    // 그대로 제출해 버린다.
    if (old.question != widget.question) {
      _hour.clear();
      _minute.clear();
    }
  }

  @override
  void dispose() {
    _hour.dispose();
    _minute.dispose();
    super.dispose();
  }

  void _submit() {
    final hour = int.tryParse(_hour.text);
    final minute = int.tryParse(_minute.text);
    if (hour == null || minute == null) return;

    widget.onSubmit(ClockAnswer(hour: hour, minute: minute));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 시계 그림만으로는 오전인지 오후인지 알 수 없다. 24시간제로
        // 답을 받는 난이도에서만 그림 위에 못박아 둔다 — 쉬움에서는
        // 이 정보 자체가 없어야 변환 단계가 사라진다.
        if (widget.question.showMeridiem) ...[
          _MeridiemChip(isAfternoon: widget.question.isAfternoon),
          const SizedBox(height: AppTheme.gapMd),
        ],
        ClockFace(
          hour: widget.question.displayHour,
          minute: widget.question.minute,
        ),
        const SizedBox(height: AppTheme.gapLg),
        if (widget.question.showMeridiem) ...[
          Text(
            widget.question.isAfternoon
                ? '오후이니 12를 더해 적어 주세요'
                : '보이는 그대로 적어 주세요',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: AppTheme.gapMd),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _NumberBox(controller: _hour, label: '시'),
            const SizedBox(width: AppTheme.gapMd),
            _NumberBox(controller: _minute, label: '분'),
          ],
        ),
        const SizedBox(height: AppTheme.gapLg),
        PressFeedback(
          child: FilledButton(onPressed: _submit, child: const Text('확인')),
        ),
      ],
    );
  }
}

class _NumberBox extends StatelessWidget {
  const _NumberBox({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 96,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: AppTheme.fontTitle, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: AppTheme.gapSm),
        Text(label, style: Theme.of(context).textTheme.bodyLarge),
      ],
    );
  }
}


/// 오전·오후 표지.
///
/// 작게 쓰면 못 보고 지나친다. 시계 바로 위에 글자를 키워 둔다.
class _MeridiemChip extends StatelessWidget {
  const _MeridiemChip({required this.isAfternoon});

  final bool isAfternoon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.gapLg, vertical: AppTheme.gapSm),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Text(
        isAfternoon ? '오후' : '오전',
        style: TextStyle(
          fontSize: AppTheme.fontTitle,
          fontWeight: FontWeight.w700,
          color: scheme.onSecondaryContainer,
        ),
      ),
    );
  }
}
