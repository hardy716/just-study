import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/answer.dart';
import '../../../domain/models/question.dart';

/// 10초 노출 → 보기에서 탭.
///
/// 노출 단계와 입력 단계를 한 위젯에 둔 이유는 둘이 한 문제의 두 국면이고
/// 사이에 다른 화면이 끼면 안 되기 때문이다. 남은 시간을 숫자로 보여준다 —
/// 막대만 있으면 얼마나 남았는지 가늠하기 어렵다.
///
/// 노출은 **먼저 끝낼 수 있다**([_finishExposure]). 다 외운 사람을 남은
/// 시간만큼 붙잡아 두면 외우는 과제가 아니라 참는 과제가 된다. 시간을
/// 줄이는 것과는 다르다 — 10초는 그대로고, 쓸지 말지를 본인이 고른다.
class MemoryBody extends StatefulWidget {
  const MemoryBody({
    super.key,
    required this.question,
    required this.onSubmit,
  });

  final MemoryQuestion question;
  final ValueChanged<Answer> onSubmit;

  @override
  State<MemoryBody> createState() => _MemoryBodyState();
}

class _MemoryBodyState extends State<MemoryBody> {
  Timer? _timer;
  late int _remaining = widget.question.exposure.inSeconds;
  final List<String> _picked = [];

  bool get _memorizing => _remaining > 0;

  @override
  void initState() {
    super.initState();
    _startExposure();
  }

  @override
  void didUpdateWidget(MemoryBody old) {
    super.didUpdateWidget(old);
    // 다음 문제가 오면 노출부터 다시 시작한다.
    //
    // `!=`가 아니라 `identical`이다. 단어가 우연히 똑같은 다음 문제를 값으로
    // 비교하면 "같은 문제"로 보여 노출이 다시 시작되지 않고, 안 보여준 단어를
    // 맞히라고 하게 된다. `MemoryQuestion`이 `==`를 재정의하지 않는 지금은
    // 둘이 같은 뜻이지만, 재정의되는 날 이 줄이 조용히 뜻을 바꾼다.
    if (!identical(old.question, widget.question)) {
      _picked.clear();
      _remaining = widget.question.exposure.inSeconds;
      _startExposure();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startExposure() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _remaining--);
      if (_remaining <= 0) timer.cancel();
    });
  }

  /// 노출을 지금 끝낸다. 남은 시간이 있어도 입력 단계로 넘어간다.
  ///
  /// 타이머를 끊는다. 두어도 다음 한 번만 돌고 `_remaining <= 0`에서 스스로
  /// 멈추지만, 그 한 번이 입력 단계에서 헛도는 재빌드를 만들고 `_remaining`을
  /// 음수로 끌고 간다. 위젯 테스트는 이것을 잡아 주지 않는다 — `dispose`가
  /// 이미 끊으므로 남은 타이머 검사에 걸리지 않는다. 막아 주는 것이 없으니
  /// 여기서 끊는다.
  void _finishExposure() {
    if (!_memorizing) return;

    _timer?.cancel();
    _timer = null;
    setState(() => _remaining = 0);
  }

  void _pick(String word) {
    if (_picked.contains(word)) return;

    setState(() => _picked.add(word));

    if (_picked.length == widget.question.words.length) {
      widget.onSubmit(SequenceAnswer(List.of(_picked)));
      // 오답이면 같은 문제에 머무르므로 선택을 비워 다시 고르게 한다.
      if (mounted) setState(_picked.clear);
    }
  }

  void _undo() {
    if (_picked.isEmpty) return;
    setState(() => _picked.removeLast());
  }

  @override
  Widget build(BuildContext context) =>
      _memorizing ? _buildExposure(context) : _buildInput(context);

  Widget _buildExposure(BuildContext context) {
    return Column(
      children: [
        Text(
          '$_remaining초 동안 외워 주세요',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),

        // 단어 아래가 아니라 위다. 아래에 두면 단어 5개부터 버튼이 화면
        // 밖으로 밀려(800x600에서 top 603px) 10초를 세는 동안 스크롤을
        // 해야 누를 수 있다. 미리 누를 염려는 없다 — "다 외웠어요"는
        // 외운 뒤에야 뜻이 생기는 말이다.
        FilledButton(
          onPressed: _finishExposure,
          child: const Text('다 외웠어요'),
        ),
        const SizedBox(height: 32),
        for (final word in widget.question.words) ...[
          Text(
            word,
            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _buildInput(BuildContext context) {
    return Column(
      children: [
        Text(
          '본 순서대로 눌러 주세요',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        Text(
          _picked.isEmpty ? '—' : _picked.join('  →  '),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            for (final word in widget.question.options)
              OutlinedButton(
                onPressed: _picked.contains(word) ? null : () => _pick(word),
                style:
                    OutlinedButton.styleFrom(minimumSize: const Size(140, 64)),
                child: Text(word, style: const TextStyle(fontSize: 24)),
              ),
          ],
        ),
        const SizedBox(height: 20),
        TextButton(
          onPressed: _picked.isEmpty ? null : _undo,
          child: const Text('하나 지우기'),
        ),
      ],
    );
  }
}
