import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/difficulty.dart';
import '../../../domain/models/quiz_type.dart';
import '../../../routing/routes.dart';
import '../../core/themes/difficulty_color.dart';
import '../../core/themes/quiz_icon.dart';
import '../../core/themes/theme.dart';
import '../../core/ui/press_feedback.dart';
import '../../core/ui/theme_toggle_button.dart';
import '../../core/view_models/theme_viewmodel.dart';

/// 난이도를 고르고 유형을 고르는 첫 화면.
///
/// 두 단계로 나누지 않는다 — 난이도 고르기 화면을 따로 두면 매일 같은
/// 자리를 눌러야 하는 사람에게 누를 것이 하나 더 는다. 난이도는 위에
/// 띠로 두고, 유형 버튼을 누르는 순간 시작한다.
///
/// `StatefulWidget`인 이유는 고른 난이도를 들고 있어야 해서다. 화면 하나에
/// 닫힌 상태라 ViewModel을 만들지 않았다 — 저장할 것도, 바깥과 나눌 것도
/// 없다.
///
/// 다만 그 상태는 라우트를 떠나면 사라진다. 그래서 [initialDifficulty]를
/// 받는다 — 퀴즈를 그만두고 돌아올 때 라우터가 주소의 난이도를 다시
/// 넣어 준다. 이것이 없으면 어려움으로 풀던 사람이 홈에 올 때마다
/// 보통으로 되돌아간다.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialDifficulty = Difficulty.normal});

  final Difficulty initialDifficulty;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// 과제 버튼에서 그림이 차지하는 칸의 너비. 반대쪽에도 같은 폭을 비워
/// 글자가 버튼 전체 기준으로 가운데 서게 한다.
const _iconSlot = 44.0;

class _HomeScreenState extends State<HomeScreen> {
  late Difficulty _difficulty = widget.initialDifficulty;

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 라우터가 같은 화면을 유지한 채 주소만 바꾸는 경우.
    if (oldWidget.initialDifficulty != widget.initialDifficulty) {
      _difficulty = widget.initialDifficulty;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 토글은 구석에만 둔다. 매일 눌러야 할 것은 아래 버튼 셋이고,
      // 테마는 한 번 맞춰 두면 다시 볼 일이 없다.
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          ThemeToggleButton(viewModel: context.read<ThemeViewModel>()),
          const SizedBox(width: AppTheme.gapSm),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '오늘 무엇을 해볼까요',
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  // 여백 셋을 함께 줄였다(32·32·16 → 24·24·8). 유형이
                  // 다섯이 되면서 800x600에서 마지막 버튼의 아래 끝이
                  // 625px — 화면 밖으로 25px 나갔다. 간격만 12로 줄여서는
                  // 609px로 모자라고, 셋을 같이 줄여야 577px로 들어온다.
                  //
                  // **버튼 높이(64)는 건드리지 않는다.** 자리를 만드는 방법이
                  // "버튼을 작게"가 되면 안 된다 — 매일 누르는 자리고,
                  // 손가락이 정확하지 않다는 전제가 그 숫자다.
                  const SizedBox(height: AppTheme.gapLg),
                  _DifficultyPicker(
                    selected: _difficulty,
                    onChanged: (d) => setState(() => _difficulty = d),
                  ),
                  const SizedBox(height: AppTheme.gapLg),
                  // 그림을 붙이는 이유는 다섯 버튼이 색도 크기도 모양도
                  // 같아서 **글자를 읽어야만** 구분됐기 때문이다. 매번 읽어야
                  // 하는 목록은 손에 익지 않는다. 글자를 대신하지 않고 옆에
                  // 붙인다 — 그림만 두면 무슨 과제인지 모르는 사람이 생긴다.
                  for (final type in QuizType.values) ...[
                    PressFeedback(
                      child: FilledButton(
                        onPressed: () =>
                            context.go(Routes.quizOf(type, _difficulty)),
                        // `FilledButton.icon`도 `Row`도 쓰지 않고 `Stack`을
                        // 쓰는 이유가 있다.
                        //
                        // `FilledButton.icon`은 그림과 글자를 묶어 가운데
                        // 두는데, 글자 길이가 제각각이라 그림이 좌우로
                        // 흔들린다. 다섯이 세로로 줄을 이루지 못하면 눈이
                        // 훑을 기준선이 없어져 그림을 붙인 뜻이 준다.
                        //
                        // `Row`에 `Expanded`를 쓰면 그림은 줄을 서지만 글자가
                        // 왼쪽으로 붙는다. 이 앱의 글자는 **전부 가운데**라
                        // 홈만 왼쪽이 되면 그게 또 어긋남이다.
                        //
                        // 그래서 그림을 고정 폭 칸에 넣고, 반대쪽에 **같은
                        // 폭의 빈 칸**을 둔다. 그림은 늘 같은 자리에 서고
                        // 가운데 남는 자리가 좌우 대칭이라 글자는 버튼 전체
                        // 기준으로 가운데 선다.
                        //
                        // `Stack`으로도 해 봤는데 안 된다. Stack 이 버튼
                        // 너비가 아니라 글자 크기에 맞춰 줄어들어서
                        // `left: 0`이 글자의 왼쪽 끝이 되고, 글자 길이에 따라
                        // 그림이 다시 흔들린다(340·328·316px로 실측됐다).
                        child: Row(
                          children: [
                            SizedBox(
                              width: _iconSlot,
                              child: Icon(
                                quizIconOf(type),
                                size: AppTheme.fontTitle,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                type.label,
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(width: _iconSlot),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.gapSm),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 난이도 세 칸.
///
/// `SegmentedButton`을 쓰지 않는다 — 기본 높이가 40이라 손가락으로 누르기
/// 작고, 선택된 칸에 체크 아이콘이 붙어 글자가 밀린다.
class _DifficultyPicker extends StatelessWidget {
  const _DifficultyPicker({required this.selected, required this.onChanged});

  final Difficulty selected;
  final ValueChanged<Difficulty> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final d in Difficulty.values)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _Cell(
                difficulty: d,
                selected: d == selected,
                onTap: () => onChanged(d),
              ),
            ),
          ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.difficulty,
    required this.selected,
    required this.onTap,
  });

  final Difficulty difficulty;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = difficultyColorOf(difficulty);

    return Material(
      // 고르지 않은 칸은 회색으로 둔다 — 셋 다 색을 칠하면 어느 것이
      // 지금 고른 것인지 색만으로는 알 수 없다.
      color: selected ? accent.background : scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Container(
          height: 56,
          alignment: Alignment.center,
          child: Text(
            difficulty.label,
            style: TextStyle(
              fontSize: AppTheme.fontHint,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color:
                  selected ? accent.foreground : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
