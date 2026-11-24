import 'package:material_ui/material_ui.dart';

import '../../core/themes/theme.dart';
import '../../core/ui/press_feedback.dart';

/// 세션이 끝난 뒤 보이는 화면.
///
/// "몇 개 맞혔다"를 쓰지 않는다 — 틀리면 넘어가지 않으므로 늘 전부 맞힌다.
/// 대신 걸린 시간과 다시 푼 횟수를 보여준다. 이 둘이 오늘과 어제를 비교할
/// 수 있는 유일한 값이다.
class ResultView extends StatelessWidget {
  const ResultView({
    super.key,
    required this.total,
    required this.elapsed,
    required this.wrongAttempts,
    required this.onHome,
  });

  final int total;
  final Duration elapsed;
  final int wrongAttempts;
  final VoidCallback onHome;

  String get _elapsedLabel {
    final minutes = elapsed.inMinutes;
    final seconds = elapsed.inSeconds % 60;
    return minutes > 0 ? '$minutes분 $seconds초' : '$seconds초';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '다 하셨습니다',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppTheme.gapXl),
        _Row(label: '푼 문제', value: '$total개'),
        const SizedBox(height: AppTheme.gapMd),
        _Row(label: '걸린 시간', value: _elapsedLabel),
        const SizedBox(height: AppTheme.gapMd),
        _Row(label: '다시 푼 횟수', value: '$wrongAttempts번'),
        const SizedBox(height: AppTheme.gapXl),
        PressFeedback(
          child: FilledButton(onPressed: onHome, child: const Text('처음으로')),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyLarge),
        Text(
          value,
          style: const TextStyle(fontSize: AppTheme.fontTitle, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
