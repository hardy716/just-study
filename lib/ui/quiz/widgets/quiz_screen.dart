import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/difficulty.dart';
import '../../../domain/models/quiz_type.dart';
import '../../../routing/routes.dart';
import '../view_models/quiz_viewmodel.dart';
import 'quiz_body.dart';

/// 한 세션을 진행하는 화면. Scaffold 조립만 한다.
///
/// `StatefulWidget`인 이유는 [QuizViewModel]의 생명주기 때문이다. 라우터가
/// 라우트를 그릴 때마다 ViewModel을 새로 만들어 넘기므로, 그것을 끊어줄
/// 자리는 이 화면뿐이다. kanban-board의 `BoardListScreen`과 같은 모양이다.
///
/// ViewModel을 여기서 만들지 **않는다.** 만들면 세션의 주인이 둘이 되고,
/// 테스트가 정해진 문제를 끼울 길이 없어진다.
class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.type,
    required this.viewModel,
    this.difficulty = Difficulty.normal,
  });

  final QuizType type;
  final Difficulty difficulty;
  final QuizViewModel viewModel;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  @override
  void didUpdateWidget(covariant QuizScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 라우터가 다시 그리면 새 ViewModel이 들어온다. 옛것을 끊지 않으면
    // 그 리스너가 남는다.
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.dispose();
    }
  }

  @override
  void dispose() {
    widget.viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text('${widget.type.label} · ${widget.difficulty.label}'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: '그만두기',
            onPressed: () => context.go(Routes.homeOf(widget.difficulty)),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: QuizBody(
                  viewModel: widget.viewModel,
                  onHome: () => context.go(Routes.homeOf(widget.difficulty)),
                ),
              ),
            ),
          ),
        ),
      );
}
