import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/answer.dart';
import '../../../domain/models/question.dart';

/// 10초 노출 → 순서대로 탭.
///
/// 노출 단계와 입력 단계를 한 위젯에 둔 이유는 둘이 한 문제의 두 국면이고
/// 사이에 다른 화면이 끼면 안 되기 때문이다. 남은 시간을 숫자로 보여준다 —
/// 막대만 있으면 얼마나 남았는지 가늠하기 어렵다.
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
