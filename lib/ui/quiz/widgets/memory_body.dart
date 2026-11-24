import 'package:material_ui/material_ui.dart';

import '../../../domain/models/answer.dart';
import '../../../domain/models/question.dart';
import '../../core/themes/theme.dart';
import '../../core/ui/press_feedback.dart';
import 'dart:async';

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
    if (_picked.contains(word)) {
      // 순서를 묻지 않는 과제에서는 다시 누르면 빠진다. '하나 지우기'는
      // 마지막 것만 지우므로, 가운데를 잘못 고른 사람이 맞게 고른 것까지
      // 지우고 다시 넣어야 했다.
      if (_canUnpick) setState(() => _picked.remove(word));
      return;
    }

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

  /// 고른 단어를 다시 눌러 뺄 수 있는가.
  ///
  /// 순서를 묻지 않는 과제에서만 그렇다. 순서를 묻는 과제는 고른 것이
  /// 순서열이라 중간을 빼면 뒤가 밀리고, 그러면 '하나 지우기'와 뜻이 겹쳐
  /// 어느 쪽이 무엇을 하는지 알 수 없게 된다.
  bool get _canUnpick => !widget.question.ordered;

  /// 입력 단계의 안내 문구.
  String get _prompt => widget.question.ordered
      ? '본 순서대로 눌러 주세요'
      : '본 단어를 모두 눌러 주세요';

  /// 고른 단어를 잇는 기호.
  ///
  /// 순서를 묻지 않는 과제에서 화살표를 쓰면 순서가 채점된다고 읽힌다 —
  /// 맞게 고른 사람이 지우고 다시 누르게 된다.
  String get _joiner => widget.question.ordered ? '  →  ' : '  ·  ';

  @override
  Widget build(BuildContext context) =>
      _memorizing ? _buildExposure(context) : _buildInput(context);

  Widget _buildExposure(BuildContext context) {
    return Column(
      children: [
        // 카운트다운과 버튼을 한 줄에 둔다. 버튼을 단어 아래에 두면 단어
        // 5개(보통)부터 화면 밖으로 밀리고, 단어 위에 따로 한 줄을 차지하게
        // 두면 이번엔 **마지막 단어**가 밀린다(800x600에서 651px). 나란히
        // 세우면 둘 다 들어온다.
        //
        // Row가 아니라 Wrap인 이유는 좁은 화면이다. 둘을 한 줄에 억지로
        // 세우면 360px 폭에서 넘친다 — Wrap은 그때 버튼을 아래로 내리고,
        // 좁은 화면은 대신 세로가 길어서 그래도 들어온다.
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 12,
          children: [
            Text(
              '$_remaining초 동안 외워 주세요',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            FilledButton(
              onPressed: _finishExposure,
              // 테마의 minimumSize는 높이만 정하고 너비는 무한대로 둔다
              // (버튼이 늘 한 줄을 다 쓰게). Wrap 안에서는 그게 매번 줄
              // 하나를 통째로 차지해 글자와 나란히 서지 못하므로, 여기서만
              // 너비를 내용에 맞춘다.
              style: FilledButton.styleFrom(minimumSize: const Size(0, 64)),
              child: const Text('다 외웠어요'),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.gapMd),
        ..._wordRows(),
      ],
    );
  }

  /// 외울 단어를 **두 열로** 놓는다.
  ///
  /// 한 줄에 하나씩 놓으면 어려움(7개)에서 마지막 단어가 화면 밖으로 밀린다
  /// — 800x600에서 732px였다. 10초를 세는 동안 스크롤해서 단어를 찾게 만들면
  /// 외우는 과제가 아니라 찾는 과제가 된다. 두 열로 놓으면 줄이 넷으로 줄어
  /// 세 난이도가 모두 한 화면에 들어온다.
  ///
  /// 글자 크기는 그대로 40이다. 줄여서 맞추는 쪽이 더 쉬웠겠지만, 읽는 사람이
  /// 50~60대라는 전제가 먼저다.
  ///
  /// `Wrap`이 아니라 `Row`를 쌓는 이유는 **홀수로 남는 마지막 단어** 때문이다.
  /// `Wrap`은 그것을 가운데에 놓는데, 순서 기억하기에서는 읽는 차례가 곧
  /// 정답이라 마지막 하나가 가운데 서면 몇 번째인지 애매해진다. 왼쪽 열에
  /// 고정해 "왼쪽에서 오른쪽, 그다음 아래"가 흔들리지 않게 한다.
  List<Widget> _wordRows() {
    final words = widget.question.words;

    return [
      for (var i = 0; i < words.length; i += 2) ...[
        Row(
          children: [
            Expanded(child: _word(context, words[i], i + 1)),
            Expanded(
              child: i + 1 < words.length
                  ? _word(context, words[i + 1], i + 2)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.gapMd),
      ],
    ];
  }

  /// 단어 하나. 순서를 묻는 과제에서는 **몇 번째인지를 함께 적는다.**
  ///
  /// 두 열로 놓으면서 생긴 빚이다. 한 줄에 하나일 때는 위에서 아래가 곧
  /// 차례였는데, 두 열이 되면 가로로 읽을지 세로로 읽을지가 사람마다
  /// 갈린다 — 전화번호부나 메뉴판은 세로로 읽는다. 세로로 읽은 사람은
  /// 본인 잘못이 아닌 오답을 받는다.
  ///
  /// 번호는 **작고 흐리게** 둔다. 단어보다 커지면 외울 것이 하나 더 느는
  /// 셈이고, 이 과제가 재려는 것은 단어와 그 차례지 숫자가 아니다.
  ///
  /// 순서를 묻지 않는 과제에는 붙이지 않는다. 거기서 번호를 보여 주면
  /// 순서가 채점된다고 읽혀, 맞게 고른 사람이 지우고 다시 누르게 된다.
  Widget _word(BuildContext context, String word, int position) {
    final text = Text(
      word,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: AppTheme.fontHeadline, fontWeight: FontWeight.w700),
    );

    if (!widget.question.ordered) return text;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          '$position.',
          style: TextStyle(
            fontSize: AppTheme.fontBody,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: AppTheme.gapSm),
        text,
      ],
    );
  }

  Widget _buildInput(BuildContext context) {
    return Column(
      children: [
        Text(
          _prompt,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: AppTheme.gapMd),
        Text(
          _picked.isEmpty ? '—' : _picked.join(_joiner),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppTheme.gapLg),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            for (final word in widget.question.options)
              _OptionButton(
                word: word,
                picked: _picked.contains(word),
                canUnpick: _canUnpick,
                onPressed: () => _pick(word),
              ),
          ],
        ),
        const SizedBox(height: AppTheme.gapMd),
        TextButton(
          onPressed: _picked.isEmpty ? null : _undo,
          child: const Text('하나 지우기'),
        ),
      ],
    );
  }
}

/// 보기 단어 하나.
///
/// 고른 것을 알아보게 하는 일이 여기서 까다롭다. 원래는 고른 버튼을 꺼서
/// (`onPressed: null`) 회색이 되게 했고, 그 '꺼짐'이 눈에도 스크린리더에도
/// 단서였다. 순서를 묻지 않는 과제는 고른 것을 다시 눌러 빼야 하므로 버튼을
/// 켜 둬야 하는데, 그러면 **두 단서가 한꺼번에 사라진다.**
///
/// 그래서 셋을 직접 준다 — 채운 색, 굵은 테두리, 그리고 [Semantics.selected].
/// 색만으로는 부족하다: 채운 색과 안 채운 버튼의 바탕은 명도 대비가 1.23:1로,
/// 상태를 알리는 데 필요한 3:1(WCAG 1.4.11)에 한참 못 미친다. 테두리가 그
/// 몫을 하고, `selected`가 화면을 못 보는 사람 몫을 한다.
///
/// [MergeSemantics]로 감싸는 이유도 그 셋째 몫 때문이다. `OutlinedButton`은
/// 자기 자신이 시맨틱 경계([Semantics.container])라 바깥의 `selected`가
/// 그냥 Semantics로만 붙으면 버튼과 **다른** 노드가 되어, 스크린리더는
/// "버튼"과 "선택됨"을 따로 둘로 읽거나 선택됨 쪽은 아예 건너뛴다. 하나로
/// 합쳐야 "선택된 사과 버튼"처럼 한 번에 읽힌다.
class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.word,
    required this.picked,
    required this.canUnpick,
    required this.onPressed,
  });

  final String word;
  final bool picked;

  /// 고른 뒤에도 눌러서 뺄 수 있는가. 순서를 묻지 않는 과제에서만 true다.
  final bool canUnpick;

  final VoidCallback onPressed;

  /// 고른 것을 **표시**해야 하는가.
  ///
  /// 뺄 수 없는 과제에서는 버튼이 꺼지므로 회색이 그 일을 한다. 거기에 색까지
  /// 칠하면 꺼진 것과 고른 것이 한 버튼에서 겹쳐 보인다.
  bool get _showAsPicked => picked && canUnpick;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return MergeSemantics(
      child: Semantics(
        selected: canUnpick ? picked : null,
        child: PressFeedback(
          enabled: !(picked && !canUnpick),
          child: OutlinedButton(
            // 순서를 묻지 않으면 고른 뒤에도 눌린다 — 그게 빼는 길이다.
            onPressed: picked && !canUnpick ? null : onPressed,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(140, 64),
              backgroundColor: _showAsPicked ? scheme.secondaryContainer : null,
              foregroundColor:
                  _showAsPicked ? scheme.onSecondaryContainer : null,
              side: _showAsPicked
                  ? BorderSide(width: 3, color: scheme.primary)
                  : null,
            ),
            child: Text(
              word,
              style: const TextStyle(fontSize: AppTheme.fontBody),
            ),
          ),
        ),
      ),
    );
  }
}
