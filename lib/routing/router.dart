import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../domain/generators/question_generator_factory.dart';
import '../domain/models/difficulty.dart';
import '../domain/models/quiz_type.dart';
import '../ui/home/widgets/home_screen.dart';
import '../ui/quiz/view_models/quiz_viewmodel.dart';
import '../ui/quiz/widgets/quiz_screen.dart';
import 'routes.dart';

/// 앱의 라우터.
///
/// **ViewModel을 여기서 만든다.** 화면이 아니라 라우터가 만드는 이유는
/// 의존성이 여기에 있기 때문이다 — `context.read`로 꺼낸 것을 생성자에
/// 넣어 내려보내면, 화면은 어떤 구현이 끼워졌는지 몰라도 된다.
/// kanban-board의 `router(AuthRepository)`와 같은 모양이다.
///
/// 만든 ViewModel을 끊는 것은 화면의 몫이다([QuizScreen]의 `dispose`).
///
/// 알 수 없는 `:type`은 홈으로 돌려보낸다. 주소창을 손으로 고친 경우인데,
/// 오류 화면을 띄워 봐야 쓰는 사람이 할 수 있는 일이 없다.
GoRouter appRouter() => GoRouter(
      initialLocation: Routes.homePath,
      routes: [
        GoRoute(
          path: Routes.homePath,
          name: Routes.homeName,
          builder: (context, state) => HomeScreen(
            initialDifficulty:
                Difficulty.parse(state.uri.queryParameters[Routes.levelQuery]),
          ),
        ),
        GoRoute(
          path: Routes.quizPath,
          name: Routes.quizName,
          redirect: (context, state) {
            final raw = state.pathParameters['type'];
            final known = QuizType.values.any((t) => t.name == raw);
            return known ? null : Routes.homePath;
          },
          builder: (context, state) {
            final type = QuizType.values.byName(state.pathParameters['type']!);
            final difficulty =
                Difficulty.parse(state.uri.queryParameters[Routes.levelQuery]);

            return QuizScreen(
              type: type,
              difficulty: difficulty,
              viewModel: QuizViewModel(
                generator: context.read<QuestionGeneratorFactory>().create(
                      type,
                      difficulty: difficulty,
                    ),
              ),
            );
          },
        ),
      ],
    );
