import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/ui/core/ui/press_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// 눌렀다는 신호가 **보이고 느껴지는지**를 붙든다.
///
/// 읽는 사람이 눌렀는지 모르면 같은 자리를 한 번 더 누른다 — 보기 화면에서는
/// 다른 답을 고르는 일이 되고, 확인 버튼에서는 중복 제출이 된다.
void main() {
  /// 햅틱 호출을 가로채 모은다.
  List<String> captureHaptics(WidgetTester tester) {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          calls.add(call.arguments as String);
        }
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    return calls;
  }

  double scaleOf(WidgetTester tester) =>
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

  Widget app({VoidCallback? onTap, bool enabled = true}) => MaterialApp(
        home: Scaffold(
          body: Center(
            child: PressFeedback(
              enabled: enabled,
              // 버튼을 그대로 감싼다 — PressFeedback 은 탭을 가로채지 않고
              // 효과만 얹는다. 이 테스트가 그 사실을 붙든다.
              child: SizedBox(
                width: 200,
                height: 80,
                child: FilledButton(
                  onPressed: onTap ?? () {},
                  child: const Text('누르기'),
                ),
              ),
            ),
          ),
        ),
      );

  testWidgets('누르지 않았을 때는 원래 크기다', (tester) async {
    await tester.pumpWidget(app());

    expect(scaleOf(tester), 1.0);
  });

  testWidgets('누르는 동안 작아진다', (tester) async {
    await tester.pumpWidget(app());

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(PressFeedback)),
    );
    await tester.pump();

    expect(scaleOf(tester), lessThan(1.0),
        reason: '모양이 움직이지 않으면 색을 잘 못 보는 사람은 눌린 줄 모른다');

    await gesture.up();
    // `pumpAndSettle`만으로는 `Future.delayed` 타이머가 비워지지 않는다.
    // 애니메이션이 아니라 그냥 타이머라서 시간을 먼저 흘려 줘야 한다.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  });

  testWidgets('누르면 진동을 보낸다', (tester) async {
    final haptics = captureHaptics(tester);
    await tester.pumpWidget(app());

    await tester.tap(find.byType(PressFeedback));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(haptics, isNotEmpty, reason: '안드로이드에서 손끝으로 받는 유일한 신호다');
  });

  testWidgets('톡 눌러도 눌린 모습이 한동안 남는다', (tester) async {
    // 짧게 누르면 눌린 모습이 스쳐서 아무도 못 본다. 손을 뗀 뒤에도
    // 최소 시간만큼은 유지해야 한다.
    await tester.pumpWidget(app());

    await tester.tap(find.byType(PressFeedback));
    await tester.pump(const Duration(milliseconds: 100));

    expect(scaleOf(tester), lessThan(1.0),
        reason: '손을 떼자마자 돌아오면 빠르게 누른 사람은 아무것도 못 본다');

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(scaleOf(tester), 1.0, reason: '결국에는 원래대로 돌아와야 한다');
  });

  testWidgets('감싼 버튼의 onPressed 를 가로채지 않는다', (tester) async {
    // Listener 를 쓰는 이유다. GestureDetector 로 감싸면 제스처 경쟁에
    // 끼어들어 버튼이 눌리지 않거나 두 번 눌릴 수 있다.
    var taps = 0;
    await tester.pumpWidget(app(onTap: () => taps++));

    await tester.tap(find.byType(FilledButton));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(taps, 1, reason: '한 번 눌렀으면 정확히 한 번 불려야 한다');
  });

  testWidgets('눌린 채로 화면이 사라져도 타이머가 남지 않는다', (tester) async {
    // 처음에 `Future.delayed`로 만들었더니 위젯이 사라진 뒤에도 타이머가
    // 살아남아서 "A Timer is still pending even after the widget tree was
    // disposed"가 났다. 화면을 빠르게 넘기면 실제로 새는 자리다.
    await tester.pumpWidget(app());

    await tester.tap(find.byType(FilledButton));
    await tester.pump(); // 아직 최소 지속 시간 안이다

    // 눌린 상태 그대로 트리를 치운다.
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));

    // 여기서 타이머가 남아 있으면 테스트 종료 시 단언이 터진다.
    expect(find.byType(PressFeedback), findsNothing);
  });

  testWidgets('누를 수 없는 것은 반응하지 않는다', (tester) async {
    final haptics = captureHaptics(tester);
    await tester.pumpWidget(app(enabled: false));

    await tester.tap(find.byType(PressFeedback));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(scaleOf(tester), 1.0);
    expect(haptics, isEmpty, reason: '눌리지 않는 것이 진동하면 눌린 줄 안다');
  });
}
