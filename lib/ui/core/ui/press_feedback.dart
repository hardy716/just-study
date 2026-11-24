import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// 눌렀다는 것을 분명히 알려 주는 껍데기.
///
/// 읽는 사람이 쉰 살에서 예순 살 사이라는 전제에서 나온 것이다. 눌렀는지
/// 모르면 **같은 자리를 한 번 더 누른다.** 보기를 고르는 화면에서 그건 곧
/// 다른 답을 고르는 일이 되고, 확인 버튼에서는 중복 제출이 된다.
///
/// 세 가지를 함께 쓴다 — 하나만으로는 놓치는 사람이 생긴다.
///
/// 1. **크기** — 눌린 동안 [_pressedScale]만큼 작아진다. 색이 바뀌는 것보다
///    모양 전체가 움직이는 쪽이 눈에 먼저 들어오고, 색을 잘 구분하지 못하는
///    사람에게도 보인다.
/// 2. **진동** — [HapticFeedback]. 웹에서는 `navigator.vibrate`로 간다.
///    **안드로이드 크롬에서만 울린다** — iOS 사파리는 이 API가 없어서 조용히
///    무시된다. 그래서 진동은 거들 뿐이고 1번이 본체다.
/// 3. **시간** — 짧게 톡 누르면 눌린 모습이 30ms만 스쳐서 아무도 못 본다.
///    [_minVisible] 동안은 손을 떼도 눌린 모습을 유지한다.
///
/// 색을 바꾸지 않는 이유가 있다. 색깔 고르기의 보기는 **색 자체가 내용**이라
/// 누를 때 색을 덧칠하면 무엇을 고른 것인지 알 수 없게 된다.
/// **탭을 가로채지 않는다.** `GestureDetector`가 아니라 [Listener]를 쓰는
/// 이유가 그것이다 — 제스처 경쟁에 끼어들지 않으므로 감싸인 버튼은 제
/// `onPressed`를 그대로 받는다. 효과만 얹고 동작은 건드리지 않는다.
class PressFeedback extends StatefulWidget {
  const PressFeedback({super.key, required this.child, this.enabled = true});

  final Widget child;

  /// 눌리지 않는 버튼을 감쌀 때 `false`. 반응하면 눌린 줄 안다.
  final bool enabled;

  /// 눌렀을 때 줄어드는 비율. 0.96보다 작으면 흔들리는 것처럼 보이고,
  /// 0.98보다 크면 움직였는지 모른다.
  static const _pressedScale = 0.96;

  /// 눌린 모습을 최소한 이만큼은 보여 준다.
  static const _minVisible = Duration(milliseconds: 140);

  /// 줄어들고 돌아오는 데 걸리는 시간. 길면 굼떠 보이고, 짧으면 못 본다.
  static const _duration = Duration(milliseconds: 90);

  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback> {
  bool _pressed = false;
  DateTime? _downAt;

  /// 들고 있어야 [dispose]에서 끊을 수 있다. `Future.delayed`로 두면 위젯이
  /// 사라진 뒤에도 타이머가 살아남는다 — 처음에 그렇게 썼다가 테스트가
  /// "A Timer is still pending even after the widget tree was disposed"로
  /// 잡아냈다. 화면을 빠르게 넘기면 실제로 새는 자리다.
  Timer? _holdTimer;

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  void _down() {
    if (!widget.enabled) return;
    _holdTimer?.cancel();
    _downAt = DateTime.now();
    HapticFeedback.selectionClick();
    setState(() => _pressed = true);
  }

  /// 손을 뗀 뒤에도 [_minVisible]이 지날 때까지 눌린 모습을 유지한다.
  void _release() {
    if (!_pressed) return;

    final downAt = _downAt;
    final shown =
        downAt == null ? PressFeedback._minVisible : DateTime.now().difference(downAt);

    if (shown >= PressFeedback._minVisible) {
      setState(() => _pressed = false);
      return;
    }

    _holdTimer?.cancel();
    _holdTimer = Timer(PressFeedback._minVisible - shown, () {
      if (mounted) setState(() => _pressed = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _down(),
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: AnimatedScale(
        scale: _pressed ? PressFeedback._pressedScale : 1,
        duration: PressFeedback._duration,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
