import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/generators/question_generator.dart';
import 'package:just_study/domain/models/answer.dart';
import 'package:just_study/domain/models/question.dart';
import 'package:just_study/domain/models/quiz_type.dart';
import 'package:just_study/ui/core/themes/theme.dart';
import 'package:just_study/ui/quiz/view_models/quiz_viewmodel.dart';
import 'package:just_study/ui/quiz/widgets/memory_body.dart';
import 'package:just_study/ui/quiz/widgets/quiz_screen.dart';
import 'package:material_ui/material_ui.dart';

const _words = ['사과', '의자', '바다'];
const _options = ['바다', '나무', '사과', '가방', '의자', '창문'];

/// 보통 난이도(단어 5개). 버튼이 화면에 들어오는지 보는 테스트가 쓴다 —
/// 단어가 3개면 아래에 둬도 보이기 때문에 3개로는 그 사고를 못 본다.
const _fiveWords = ['사과', '의자', '바다', '연필', '구름'];
const _fiveOptions = [
  '바다', '나무', '사과', '가방', '의자', '창문', '연필', '구름',
];

/// 늘 같은 보통 난이도 문제(단어 5개)를 내는 생성기.
class _FixedMemoryGenerator implements QuestionGenerator {
  @override
  Question next() => const MemoryQuestion(
        words: _fiveWords,
        options: _fiveOptions,
      );
}

/// 어려움 난이도(단어 7개). 홀수라 두 열로 놓으면 마지막 하나가 남는다 —
/// 그 하나가 어디에 서는지가 순서 기억하기에서 중요하다.
const _sevenWords = ['사과', '의자', '바다', '연필', '구름', '나무', '가방'];
const _sevenOptions = [
  '사과', '의자', '바다', '연필', '구름', '나무', '가방', '창문', '시계', '신발',
];

/// 늘 같은 어려움 문제(단어 7개)를 내는 생성기.
class _FixedHardMemoryGenerator implements QuestionGenerator {
  @override
  Question next() => const MemoryQuestion(
        words: _sevenWords,
        options: _sevenOptions,
      );
}

/// 노출·입력 두 단계가 모두 기본 뷰포트(800x600)보다 길어질 수 있다.
/// 실제 앱도 `SingleChildScrollView` 안에 있다([QuizScreen]).
Widget _app({
  bool ordered = true,
  List<Answer>? submitted,
  List<String> words = _words,
  List<String> options = _options,
}) =>
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: MemoryBody(
            question: MemoryQuestion(
              words: words,
              options: options,
              ordered: ordered,
            ),
            onSubmit: (answer) => submitted?.add(answer),
          ),
        ),
      ),
    );

/// `word` 버튼이 지금 눌릴 수 있는지.
bool _enabled(WidgetTester tester, String word) =>
    tester
        .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, word))
        .onPressed !=
    null;

/// `word` 버튼에 칠해진 배경색. 안 칠했으면 null.
Color? _background(WidgetTester tester, String word) => tester
    .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, word))
    .style
    ?.backgroundColor
    ?.resolve(const <WidgetState>{});

void main() {
  testWidgets('노출 중에는 바로 풀기 버튼이 보인다', (tester) async {
    await tester.pumpWidget(_app());

    expect(find.text('10초 동안 외워 주세요'), findsOneWidget);
    expect(find.text('다 외웠어요'), findsOneWidget);

    // 64px는 장식이 아니다 — 손가락이 정확하지 않아도 눌려야 한다.
    expect(
      tester.getSize(find.widgetWithText(FilledButton, '다 외웠어요')).height,
      AppTheme.minTapHeight,
    );
  });

  testWidgets('바로 풀기를 누르면 그 자리에서 입력 단계로 간다', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.text('다 외웠어요'));
    await tester.pump();

    expect(find.text('본 순서대로 눌러 주세요'), findsOneWidget);
    expect(find.text('다 외웠어요'), findsNothing);
    expect(find.textContaining('초 동안 외워 주세요'), findsNothing);
  });

  testWidgets('버튼을 안 눌러도 10초가 지나면 입력 단계로 간다', (tester) async {
    await tester.pumpWidget(_app());

    await tester.pump(const Duration(seconds: 10));

    expect(find.text('본 순서대로 눌러 주세요'), findsOneWidget);
    expect(find.text('다 외웠어요'), findsNothing);
  });

  testWidgets('단어가 같은 다음 문제가 와도 노출이 다시 시작된다', (tester) async {
    // 값으로 같고 인스턴스로 다른 두 문제. `const`로 쓰면 Dart가 같은
    // 인스턴스로 합쳐 버려(canonicalization) 이 테스트가 아무것도 보지
    // 않으므로, 리스트를 새로 만들어 인스턴스를 갈라 둔다.
    MemoryQuestion sameWords() => MemoryQuestion(
          words: List<String>.of(_words),
          options: List<String>.of(_options),
        );

    final first = sameWords();
    final second = sameWords();
    expect(identical(first, second), isFalse, reason: '테스트 전제');

    Widget app(MemoryQuestion q) => MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: MemoryBody(question: q, onSubmit: (_) {}),
            ),
          ),
        );

    await tester.pumpWidget(app(first));
    await tester.tap(find.text('다 외웠어요'));
    await tester.pump();
    expect(find.text('본 순서대로 눌러 주세요'), findsOneWidget);

    // 같은 위젯 자리에 다음 문제를 넣는다. Key를 주지 않으므로 element가
    // 재사용되고 didUpdateWidget이 불린다 — quiz_body가 Key를
    // identityHashCode로 만드는 것과 같은 상황이다.
    await tester.pumpWidget(app(second));
    await tester.pump();

    expect(find.text('10초 동안 외워 주세요'), findsOneWidget,
        reason: '단어가 같다고 노출을 건너뛰면 안 보여준 단어를 맞히라고 하게 된다');

    // 글자만 보면 안 된다 — `_remaining`만 되돌리고 타이머를 다시 켜지
    // 않으면 '10초'에서 멈춘 채로 영원히 노출 화면이 된다.
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('9초 동안 외워 주세요'), findsOneWidget);
  });

  testWidgets('실제 화면에서도 스크롤 없이 버튼을 누를 수 있다', (tester) async {
    // 이 테스트만 QuizScreen을 통째로 세운다. MemoryBody만 세우면 앱바와
    // 문제 번호·진행 막대가 빠져서 같은 내용이 100px 가까이 짧아지고, 버튼이
    // 화면 밖으로 밀리는 것을 못 본다 — 실제로 밀리는 것은 그 틀 안에서다.
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: QuizScreen(
        type: QuizType.memory,
        viewModel: QuizViewModel(generator: _FixedMemoryGenerator()),
      ),
    ));

    final button = find.widgetWithText(FilledButton, '다 외웠어요');
    expect(tester.getBottomRight(button).dy, lessThan(600),
        reason: '버튼이 화면 밖이면 10초를 세는 동안 스크롤을 해야 누를 수 있다');

    // ensureVisible을 부르지 않는다 — 스크롤 없이 닿아야 하는 것이 요점이다.
    await tester.tap(button);
    await tester.pump();

    expect(find.text('본 순서대로 눌러 주세요'), findsOneWidget);
  });

  testWidgets('보통에서는 외울 단어가 모두 화면에 들어온다', (tester) async {
    // 버튼을 넣으면서 한 번 깨뜨린 자리다. 단어 위에 버튼이 한 줄을
    // 차지하자 마지막 단어가 651px로 밀려났다(화면은 600). 10초를 세는
    // 동안 스크롤해서 단어를 찾게 만들면 외우는 과제가 아니게 된다.
    //
    // 어려움(7개)은 이 전에도 넘쳤다 — 그건 이 태스크가 만든 것이 아니라
    // 따로 볼 일이다.
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: QuizScreen(
        type: QuizType.memory,
        viewModel: QuizViewModel(generator: _FixedMemoryGenerator()),
      ),
    ));

    expect(tester.getBottomRight(find.text(_fiveWords.last)).dy, lessThan(600),
        reason: '마지막 단어가 화면 밖이면 보여주지 않은 것과 같다');
  });

  testWidgets('단어 기억하기는 순서를 요구하지 않는다고 안내한다', (tester) async {
    await tester.pumpWidget(_app(ordered: false));

    await tester.tap(find.text('다 외웠어요'));
    await tester.pump();

    expect(find.text('본 단어를 모두 눌러 주세요'), findsOneWidget);
    expect(find.text('본 순서대로 눌러 주세요'), findsNothing);
  });

  testWidgets('순서를 묻는 과제만 고른 단어를 화살표로 잇는다', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.text('다 외웠어요'));
    await tester.pump();
    // 탭 사이마다 pump한다 — 고른 단어 버튼은 비활성이 되므로, 다시 그리기
    // 전에 두 번째를 누르면 옛 트리를 누르는 셈이 된다.
    await tester.tap(find.widgetWithText(OutlinedButton, '사과'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, '바다'));
    await tester.pump();

    expect(find.text('사과  →  바다'), findsOneWidget);
  });

  testWidgets('순서를 묻지 않는 과제는 화살표를 쓰지 않는다', (tester) async {
    await tester.pumpWidget(_app(ordered: false));

    await tester.tap(find.text('다 외웠어요'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, '사과'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, '바다'));
    await tester.pump();

    expect(find.text('사과  ·  바다'), findsOneWidget);
    expect(find.textContaining('→'), findsNothing);
  });

  testWidgets('단어를 다 고르면 누른 순서대로 답이 올라간다', (tester) async {
    // 순서를 묻지 않아도 누른 순서대로 올린다 — 순서를 버리는 것은
    // 채점의 일이고, 화면은 사람이 한 일을 그대로 전한다.
    final submitted = <Answer>[];
    await tester.pumpWidget(_app(ordered: false, submitted: submitted));

    await tester.tap(find.text('다 외웠어요'));
    await tester.pump();
    for (final word in ['바다', '사과', '의자']) {
      await tester.tap(find.widgetWithText(OutlinedButton, word));
      await tester.pump();
    }

    expect(submitted, hasLength(1));
    expect((submitted.single as SequenceAnswer).words, ['바다', '사과', '의자']);
  });

  testWidgets('순서를 묻지 않으면 고른 단어를 다시 눌러 뺀다', (tester) async {
    final submitted = <Answer>[];
    await tester.pumpWidget(_app(ordered: false, submitted: submitted));

    await tester.tap(find.text('다 외웠어요'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, '사과'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, '바다'));
    await tester.pump();

    expect(find.text('사과  ·  바다'), findsOneWidget);

    // 가운데가 아니라 **먼저** 고른 것을 뺀다 — LIFO로는 안 되는 일이다.
    await tester.tap(find.widgetWithText(OutlinedButton, '사과'));
    await tester.pump();

    expect(find.text('사과  ·  바다'), findsNothing);

    // 뺀 뒤에 다시 고를 수 있고, 답은 세 개가 다 차야 올라간다.
    expect(submitted, isEmpty);
    await tester.tap(find.widgetWithText(OutlinedButton, '의자'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, '사과'));
    await tester.pump();

    expect((submitted.single as SequenceAnswer).words, ['바다', '의자', '사과']);
  });

  testWidgets('순서를 묻는 과제에서는 고른 단어가 꺼진 채로 남는다', (tester) async {
    // 고른 것이 순서열이라 중간을 빼면 뒤가 밀린다. '하나 지우기'만 쓴다.
    await tester.pumpWidget(_app());

    await tester.tap(find.text('다 외웠어요'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, '사과'));
    await tester.pump();

    expect(_enabled(tester, '사과'), isFalse);
    expect(_enabled(tester, '의자'), isTrue);
  });

  testWidgets('순서를 묻지 않으면 고른 단어도 눌릴 수 있고 색으로 구별된다', (tester) async {
    // 누를 수 있게만 해 두고 모양을 그대로 두면, 무엇을 골랐는지 버튼만
    // 봐서는 알 수 없다 — 꺼져서 회색이던 것이 단서였기 때문이다.
    await tester.pumpWidget(_app(ordered: false));

    await tester.tap(find.text('다 외웠어요'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, '사과'));
    await tester.pump();

    expect(_enabled(tester, '사과'), isTrue);
    expect(_background(tester, '사과'), isNotNull);
    expect(_background(tester, '의자'), isNull);
  });

  testWidgets('좁은 화면에서도 노출 화면이 넘치지 않는다', (tester) async {
    // Wrap을 Row로 "정리"하면 360px 폭에서 넘친다. 테스트가 없으면 그
    // 변경이 초록으로 지나간다.
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(words: _fiveWords, options: _fiveOptions));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('다 외웠어요'), findsOneWidget);
  });

  testWidgets('어두운 테마에서도 고른 단어를 알아볼 수 있다', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: MemoryBody(
            question: const MemoryQuestion(
              words: _words,
              options: _options,
              ordered: false,
            ),
            onSubmit: _ignore,
          ),
        ),
      ),
    ));

    await tester.tap(find.text('다 외웠어요'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, '사과'));
    await tester.pump();

    expect(_background(tester, '사과'), isNotNull);
    expect(_background(tester, '의자'), isNull);
  });

  testWidgets('고른 단어는 스크린리더에도 고른 것으로 보인다', (tester) async {
    // 꺼지지 않으니 isEnabled가 단서가 되지 못한다. selected를 직접 준다 —
    // 이것이 없으면 화면을 못 보는 사람에게 고른 단어와 안 고른 단어가
    // 완전히 같게 보인다.
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(ordered: false));

    await tester.tap(find.text('다 외웠어요'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, '사과'));
    await tester.pump();

    expect(
      tester.getSemantics(find.widgetWithText(OutlinedButton, '사과')),
      matchesSemantics(
        label: '사과',
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
        hasFocusAction: true,
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
      ),
    );

    handle.dispose();
  });

  testWidgets('순서를 묻는 과제는 고른 단어를 선택됨으로 표시하지 않는다', (tester) async {
    // 뺄 수 없는 과제는 버튼이 꺼지는 쪽으로 상태를 알린다 — selected를
    // 더 얹으면 두 단서가 겹쳐 뜻이 흐려진다.
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app());

    await tester.tap(find.text('다 외웠어요'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, '사과'));
    await tester.pump();

    expect(
      tester.getSemantics(find.widgetWithText(OutlinedButton, '사과')),
      matchesSemantics(
        label: '사과',
        hasTapAction: false,
        hasFocusAction: true,
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        isFocusable: true,
      ),
    );

    handle.dispose();
  });

  testWidgets('하나 지우기도 최소 높이를 지킨다', (tester) async {
    // 글자만 있는 버튼이라 테마가 높이를 정해 주지 않으면 Material 기본값
    // 48px로 그려진다. 손가락이 정확하지 않다는 전제는 이 버튼에도 똑같다.
    await tester.pumpWidget(_app(ordered: false));

    await tester.tap(find.text('다 외웠어요'));
    await tester.pump();

    expect(
      tester.getSize(find.widgetWithText(TextButton, '하나 지우기')).height,
      AppTheme.minTapHeight,
    );
  });

  testWidgets('어려움에서도 외울 단어가 모두 화면에 들어온다', (tester) async {
    // 한 줄에 하나씩 놓던 때는 마지막 단어가 732px였다 — 화면은 600이다.
    // 10초를 세는 동안 스크롤해서 단어를 찾게 만들면 외우는 과제가 아니다.
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: QuizScreen(
        type: QuizType.memory,
        viewModel: QuizViewModel(generator: _FixedHardMemoryGenerator()),
      ),
    ));

    expect(tester.getBottomRight(find.text(_sevenWords.last)).dy,
        lessThan(600),
        reason: '마지막 단어가 화면 밖이면 보여주지 않은 것과 같다');
  });

  testWidgets('단어를 두 열로 놓고, 홀수로 남는 마지막은 왼쪽 열에 둔다', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: QuizScreen(
        type: QuizType.memory,
        viewModel: QuizViewModel(generator: _FixedHardMemoryGenerator()),
      ),
    ));

    Offset at(String word) => tester.getCenter(find.text(word));

    // 1·2번째는 같은 줄의 서로 다른 열.
    expect(at(_sevenWords[0]).dy, at(_sevenWords[1]).dy);
    expect(at(_sevenWords[0]).dx, lessThan(at(_sevenWords[1]).dx));

    // 3번째는 다음 줄의 왼쪽 — 읽는 차례가 "오른쪽 다음 아래"여야 한다.
    expect(at(_sevenWords[2]).dy, greaterThan(at(_sevenWords[0]).dy));
    expect(at(_sevenWords[2]).dx, at(_sevenWords[0]).dx);

    // 홀수로 남는 7번째는 가운데가 아니라 왼쪽 열. 가운데에 서면 순서
    // 기억하기에서 몇 번째인지 애매해진다.
    expect(at(_sevenWords[6]).dx, at(_sevenWords[0]).dx);
  });

  testWidgets('순서 기억하기는 단어마다 몇 번째인지 적는다', (tester) async {
    // 두 열로 놓으면서 생긴 빚이다. 가로로 읽을지 세로로 읽을지가 사람마다
    // 갈리고, 세로로 읽은 사람은 본인 잘못이 아닌 오답을 받는다.
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: QuizScreen(
        type: QuizType.memory,
        viewModel: QuizViewModel(generator: _FixedHardMemoryGenerator()),
      ),
    ));

    for (var i = 1; i <= _sevenWords.length; i++) {
      expect(find.text('$i.'), findsOneWidget, reason: '$i번째 번호');
    }

    // 번호는 단어보다 작아야 한다 — 커지면 외울 것이 하나 더 느는 셈이다.
    final number = tester.widget<Text>(find.text('1.')).style!.fontSize!;
    final word = tester.widget<Text>(find.text(_sevenWords.first)).style!.fontSize!;
    expect(number, lessThan(word));
  });

  testWidgets('단어 기억하기에는 번호를 붙이지 않는다', (tester) async {
    // 순서를 안 보는 과제에 번호를 보여 주면 순서가 채점된다고 읽힌다.
    await tester.pumpWidget(_app(ordered: false));

    expect(find.text('1.'), findsNothing);
    expect(find.text('2.'), findsNothing);
    expect(find.text(_words.first), findsOneWidget);
  });
}

void _ignore(Answer _) {}
