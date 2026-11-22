# 단어 기억하기 과제 + 노출 건너뛰기 버튼 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** '순서 기억하기'에서 순서 판정만 뺀 '단어 기억하기' 과제를 네 번째 유형으로 추가하고, 두 기억 과제의 10초 노출을 사용자가 먼저 끝낼 수 있는 버튼을 넣는다.

**Architecture:** 과제를 둘로 쪼개지 않는다. `MemoryQuestion`에 `ordered` 플래그를 두고 — `ClockQuestion.showMeridiem`과 똑같은 모양이다 — 생성·노출·보기 구성은 전부 공유하고 **채점과 안내 문구만** 갈린다. 새 `QuizType.word`가 팩토리에서 `MemoryQuestionGenerator(ordered: false)`로 배선된다. 노출 건너뛰기는 `MemoryBody`의 상태 전이(`_remaining = 0` + 타이머 취소)로, 새 위젯도 새 상태도 만들지 않는다. **lib에 새 파일이 생기지 않는다.**

**Tech Stack:** Flutter 3.41 / Dart 3 · provider · go_router · flutter_test

**난이도별 단어 수는 이미 `MemoryQuestionGenerator._wordCount`에 3·5·7로 있다** — 새 과제는 그것을 그대로 쓴다. 노출 시간 10초도 그대로다.

---

## File Structure

| 파일 | 하는 일 | 이 계획에서 |
|---|---|---|
| `lib/domain/models/quiz_type.dart` | 유형 열거. `name`이 URL에 들어간다 | `word('단어 기억하기')` 추가 |
| `lib/domain/models/question.dart` | 문제 모델 | `MemoryQuestion.ordered` 추가 |
| `lib/domain/grading/grade.dart` | 채점 | `ordered`에 따라 순서 비교/집합 비교 |
| `lib/domain/grading/hint.dart` | 힌트 | 순서 안 묻는 과제의 문구 분기 |
| `lib/domain/generators/memory_question_generator.dart` | 기억 문제 생성 | `ordered` 인자를 받아 문제에 심는다 |
| `lib/domain/generators/question_generator_factory.dart` | 유형→생성기 | `QuizType.word` 분기 |
| `lib/ui/quiz/widgets/memory_body.dart` | 노출+입력 화면 | 건너뛰기 버튼 · `ordered`별 문구 |

**손대지 않는 파일과 그 이유:**
- `home_screen.dart` — `QuizType.values`를 돌며 버튼을 만든다. 유형이 늘면 버튼이 저절로 는다
- `router.dart` / `routes.dart` — 경로를 `QuizType.name`으로 조립·판별한다. `/quiz/word`가 저절로 동작한다
- `quiz_body.dart` — `MemoryQuestion` 분기가 이미 있고, 두 과제가 같은 클래스를 쓰므로 그대로다
- `config/dependencies.dart` — 새 의존성이 없다

**새로 만드는 테스트 파일:** `test/domain/models/quiz_type_test.dart`, `test/ui/quiz/memory_body_test.dart`

## 실행 순서

번호 순이 아니다. **1 → 2 → 3 → 5 → 6 → 6b → 4 → 7 → 8 → 9.**

Task 4가 `QuizType.word`와 팩토리 배선을 넣는 순간 과제가 켜진다 — 홈에 버튼이 생기고 `/quiz/word`가 열린다. 그런데 입력 화면 문구를 고치는 것은 Task 6이다. 번호 순으로 하면 그 사이 두 커밋 동안 '단어 기억하기'가 "본 순서대로 눌러 주세요"라고 말하며 고른 단어를 `→`로 잇는다. 힌트에서 막으려던 바로 그 오해를, 더 비싼 자리에서 하게 된다 — 힌트는 틀린 사람만 보지만 이 문구는 전원이 본다.

Task 6을 앞으로 당기는 것으로는 안 된다. Task 6의 테스트가 입력 단계로 가려고 Task 5의 "다 외웠어요" 버튼을 누르기 때문이다. 그래서 **Task 4를 뒤로** 보낸다 — 켜는 커밋이 마지막에 오고, 켜질 때는 켜지는 것이 이미 다 맞다.

Task 7은 Task 4가 만든 주소를 확인하므로 그 뒤에 그대로 남는다.

---

## Task 1: 순서를 묻지 않는 채점

`MemoryQuestion.ordered`를 만들고, false일 때 순서를 보지 않게 한다. `ordered`의 기본값은 **true**다 — 먼저 있던 과제가 '순서 기억하기'라서, 이 값을 적지 않은 기존 코드와 테스트는 모두 그 과제를 뜻한다.

**Files:**
- Modify: `lib/domain/models/question.dart:91-114`
- Modify: `lib/domain/grading/grade.dart:9-25`
- Test: `test/domain/grading/grade_test.dart:43-68` 뒤에 추가

- [ ] **Step 1: Write the failing test**

`test/domain/grading/grade_test.dart`의 `group('순서 기억', ...)` 블록이 닫히는 `});` 바로 뒤, `test('문제와 답의 종류가 어긋나면 오답', ...)` 앞에 아래를 넣는다.

```dart
  group('단어 기억 (순서 무관)', () {
    const question = MemoryQuestion(
      words: ['사과', '의자', '바다', '연필', '구름'],
      options: ['구름', '의자', '사과', '나무', '바다', '가방', '연필', '창문'],
      ordered: false,
    );

    test('순서까지 같으면 정답', () {
      expect(
        isCorrect(
            question, const SequenceAnswer(['사과', '의자', '바다', '연필', '구름'])),
        isTrue,
      );
    });

    test('단어가 같으면 순서가 달라도 정답', () {
      expect(
        isCorrect(
            question, const SequenceAnswer(['구름', '연필', '바다', '의자', '사과'])),
        isTrue,
      );
    });

    test('하나라도 다른 단어가 섞이면 오답', () {
      expect(
        isCorrect(
            question, const SequenceAnswer(['사과', '의자', '바다', '연필', '나무'])),
        isFalse,
      );
    });

    test('개수가 모자라면 오답', () {
      expect(isCorrect(question, const SequenceAnswer(['사과', '의자'])), isFalse);
    });

    test('같은 단어를 두 번 고르면 개수가 맞아도 오답', () {
      // 화면이 중복 선택을 막고 있지만 채점이 거기에 기대지는 않는다.
      expect(
        isCorrect(
            question, const SequenceAnswer(['사과', '사과', '바다', '연필', '구름'])),
        isFalse,
      );
    });
  });
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/domain/grading/grade_test.dart`
Expected: 컴파일 실패 — `No named parameter with the name 'ordered'`

- [ ] **Step 3: Add the `ordered` field**

`lib/domain/models/question.dart`의 `MemoryQuestion` 클래스 전체(91~114행)를 아래로 바꾼다.

```dart
/// 단어를 보여준 뒤 보기에서 고르게 하는 문제.
///
/// 두 과제가 이 하나를 공유한다 — [ordered]가 true면 '순서 기억하기',
/// false면 '단어 기억하기'다. 클래스를 둘로 쪼개지 않은 이유는
/// [ClockQuestion.showMeridiem]과 같다: 노출 시간, 보기 구성, 오답 개수가
/// 전부 같고 **판정 하나만** 다르다. 쪼개면 생성기·화면·보기 구성이 두 벌이
/// 되고, 둘을 같이 고치는 것을 잊는 날이 온다.
final class MemoryQuestion extends Question {
  const MemoryQuestion({
    required this.words,
    required this.options,
    this.ordered = true,
    this.exposure = const Duration(seconds: 10),
  });

  /// 외워야 할 단어. 난이도에 따라 3·5·7개다.
  ///
  /// [ordered]가 true면 **이 순서가 정답이다.** false면 순서는 보지 않고
  /// 같은 단어가 다 나왔는지만 본다.
  final List<String> words;

  /// 입력 단계에서 뿌릴 보기. [words] 전부와 오답 3개가 섞여 있다.
  final List<String> options;

  /// 순서까지 맞혀야 하는가.
  ///
  /// 기본이 true인 이유는 먼저 있던 과제가 '순서 기억하기'라서다 —
  /// 이 값을 적지 않은 자리는 모두 그 과제를 뜻한다.
  final bool ordered;

  /// 단어를 보여주는 시간.
  ///
  /// 생성기가 아니라 문제가 들고 있다. 화면이 생성기 구현체를 알면 안
  /// 되기 때문이고(아키텍처 테스트가 그것을 본다), 난이도를 조절하게
  /// 되면 이 값이 문제마다 달라질 자리이기 때문이다.
  final Duration exposure;

  @override
  String toString() =>
      'MemoryQuestion(${ordered ? '순서' : '단어'}: ${words.join(',')})';
}
```

- [ ] **Step 4: Branch the grading**

`lib/domain/grading/grade.dart:15`의 `MemoryQuestion` 줄을 바꾼다.

바꾸기 전:
```dart
      (MemoryQuestion q, SequenceAnswer a) => _sameSequence(q.words, a.words),
```

바꾼 뒤:
```dart
      // 같은 문제 클래스를 쓰지만 판정이 갈린다 — 순서 기억하기는 순서까지,
      // 단어 기억하기는 단어만 본다.
      (MemoryQuestion q, SequenceAnswer a) => q.ordered
          ? _sameSequence(q.words, a.words)
          : _sameWords(q.words, a.words),
```

그리고 파일 끝의 `_sameSequence` 함수 뒤에 아래를 붙인다.

```dart
/// 순서를 보지 않고 **같은 단어가 다 나왔는지만** 본다.
///
/// 길이만 맞으면 통과시키지 않는다 — 같은 단어를 두 번 고른 답은 개수가
/// 맞아도 오답이다. 화면이 중복 선택을 막고 있지만 채점이 거기에 기대면,
/// 화면을 고치는 순간 채점이 조용히 틀린다.
bool _sameWords(List<String> expected, List<String> actual) {
  if (expected.length != actual.length) return false;

  final picked = actual.toSet();
  return picked.length == actual.length && picked.containsAll(expected);
}
```

- [ ] **Step 5: Run tests to verify they pass**

Run: `flutter test test/domain/grading/grade_test.dart`
Expected: PASS — 14개 (기존 9개 + 새 5개)

- [ ] **Step 6: Run the whole suite**

Run: `flutter test`
Expected: `All tests passed!` — 94개. 기존 '순서 기억' 테스트가 `ordered`를 적지 않고도 순서를 요구하면서 통과하는 것이 기본값 true의 증거다.

- [ ] **Step 7: Commit**

```bash
git add lib/domain/models/question.dart lib/domain/grading/grade.dart test/domain/grading/grade_test.dart
git commit -m "feat: 순서를 묻지 않는 기억 문제 채점"
```

---

## Task 2: 순서를 묻지 않는 과제의 힌트 + Task 1 리뷰에서 넘어온 것

'첫 번째 단어는 …'은 순서가 있는 과제의 말이다. 순서를 보지 않는 과제에서 그 문구를 쓰면, 고른 순서가 채점된다고 읽힌다.

Task 1 코드 리뷰에서 네 가지가 넘어왔다. 모두 Task 1이 만든 `ordered` 분기의 뒤처리라 여기서 함께 한다 — 특히 첫 번째는 **지금 틀린 말이 코드에 남아 있는 것**이라 Task 3 이후로 미룰 수 없다.

**Files:**
- Modify: `lib/domain/grading/hint.dart:4-19`
- Modify: `lib/domain/models/answer.dart:21` — 이제 거짓이 된 doc comment
- Modify: `lib/domain/models/question.dart` — `MemoryQuestion` docstring 한 줄 추가
- Modify: `lib/domain/grading/grade.dart` — `_sameWords`를 대칭으로
- Test: `test/domain/grading/hint_test.dart` (새 테스트 1개)
- Test: `test/domain/grading/grade_test.dart` (테스트 이름 1개 수정 + 새 테스트 1개)

- [ ] **Step 1: Write the failing hint test**

`test/domain/grading/hint_test.dart`의 마지막 테스트(`test('기억하기 힌트는 첫 단어만 알려준다', ...)`) 뒤, `main`을 닫는 `}` 앞에 넣는다.

```dart
  test('단어 기억하기 힌트는 순서를 말하지 않는다', () {
    final hint = hintFor(const MemoryQuestion(
      words: ['사과', '의자', '바다', '연필', '구름'],
      options: ['구름', '의자', '사과', '나무', '바다', '가방', '연필', '창문'],
      ordered: false,
    ));

    expect(hint, contains('사과'));
    expect(hint, isNot(contains('의자')));
    expect(hint, isNot(contains('첫 번째')));
  });
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/domain/grading/hint_test.dart`
Expected: FAIL — `Expected: not contains '첫 번째'` (지금은 두 과제가 같은 문구를 쓴다)

- [ ] **Step 3: Branch the hint**

`lib/domain/grading/hint.dart`에서 `hintFor`의 docstring 한 줄과 `MemoryQuestion` 분기를 바꾼다.

바꾸기 전 (7행):
```dart
/// 답을 알려주지 않는다 — 푸는 방법만 말한다. 기억하기만 첫 단어를 주는데,
/// 그건 방법을 설명할 수 없는 과제라서다.
```

바꾼 뒤:
```dart
/// 답을 알려주지 않는다 — 푸는 방법만 말한다. 기억하기 두 과제만 단어
/// 하나를 주는데, 그건 방법을 설명할 수 없는 과제라서다.
```

바꾸기 전 (18행):
```dart
      MemoryQuestion(:final words) => '첫 번째 단어는 "${words.first}"입니다.',
```

바꾼 뒤:
```dart
      // 순서를 보지 않는 과제에 "첫 번째"라고 말하면, 고른 순서가 채점된다고
      // 읽힌다 — 맞게 고른 사람이 지우고 다시 누르게 된다.
      MemoryQuestion(ordered: true, :final words) =>
        '첫 번째 단어는 "${words.first}"입니다.',
      MemoryQuestion(:final words) => '단어 하나는 "${words.first}"입니다.',
```

여기서 구조 분해 패턴(`MemoryQuestion(ordered: true, :final words)`)을 쓰는 것은 `grade.dart`가 같은 플래그를 삼항 연산자로 가른 것과 다르다. **의도한 차이다** — `grade.dart`는 두 갈래가 인자가 같은 헬퍼 호출이라 `switch` 가지를 하나 더 두면 `SequenceAnswer a` 매칭이 두 번 적히고, 여기는 두 갈래가 서로 다른 문자열 리터럴이라 가지로 가르는 쪽이 짧다. 통일하려고 어느 한쪽을 고치지 않는다.

- [ ] **Step 4: Run hint tests to verify they pass**

Run: `flutter test test/domain/grading/hint_test.dart`
Expected: PASS — 15개 (기존 14개 + 새 1개)

- [ ] **Step 5: Fix the `SequenceAnswer` doc comment (리뷰에서 넘어온 것)**

Task 1이 `MemoryQuestion.words`의 "이 순서가 정답이다"를 `ordered`에 걸어 조건부로 바꿨는데, 답 쪽에 있는 같은 주장은 그대로 남았다. 이제 거짓이다 — 순서가 맞아야 정답인 것은 `ordered`가 true일 때만이다. 이 저장소는 doc comment가 설계 기록이므로, 틀린 채점 규칙이 적혀 있는 것은 아무것도 안 적힌 것보다 나쁘다.

`lib/domain/models/answer.dart:21`을 바꾼다.

바꾸기 전:
```dart
/// 순서가 있는 답. 길이와 순서가 모두 맞아야 정답이다.
final class SequenceAnswer extends Answer {
```

바꾼 뒤:
```dart
/// 고른 순서를 그대로 담은 답.
///
/// 순서를 채점에 쓸지는 **문제가 정한다**([MemoryQuestion.ordered]) —
/// 화면은 사람이 누른 순서를 버리지 않고 올리고, 버릴지 말지는 채점의
/// 일이다. 그래서 '단어 기억하기'도 이 답을 쓴다.
final class SequenceAnswer extends Answer {
```

`answer.dart`가 `MemoryQuestion`을 doc 링크로 가리키게 되지만 import는 필요 없다 — doc comment의 대괄호 링크는 해석되지 않으면 그냥 글자로 남고, `dart analyze`는 그것을 오류로 보지 않는다. **`import`를 추가하지 마라.** 모델끼리 import가 생기면 `answer.dart`가 `question.dart`를 알게 된다.

- [ ] **Step 6: Note the `==` prohibition where the class is (리뷰에서 넘어온 것)**

`lib/ui/quiz/widgets/quiz_body.dart:83-85`는 `MemoryQuestion`이 `==`를 재정의하지 않는다는 사실에 **기대고** 있다(그래서 Key가 `identityHashCode`다). 그런데 그 사실이 적혀 있는 곳은 그 소비자뿐이고, Task 1이 `MemoryQuestion` docstring에 "`ClockQuestion.showMeridiem`과 같다"를 넣으면서 `ClockQuestion`을 보라고 가리켰다 — 그 클래스는 `==`를 재정의한다. 나중에 일관성을 맞추려고 여기에 `==`를 넣고 Key를 `ValueKey(q)`로 "정리"하면, 쉬움에서 같은 단어 셋이 연달아 나올 때 노출 타이머가 다시 시작되지 않는다. 안 보여준 단어를 맞히라고 하는 셈이고, 아무 오류도 안 난다.

`lib/domain/models/question.dart`의 `MemoryQuestion` docstring 끝에 한 문단을 더한다.

바꾸기 전:
```dart
/// [ClockQuestion.showMeridiem]과 같다: 노출 시간, 보기 구성, 오답 개수가
/// 전부 같고 **판정 하나만** 다르다. 쪼개면 생성기·화면·보기 구성이 두 벌이
/// 되고, 둘을 같이 고치는 것을 잊는 날이 온다.
final class MemoryQuestion extends Question {
```

바꾼 뒤:
```dart
/// [ClockQuestion.showMeridiem]과 같다: 노출 시간, 보기 구성, 오답 개수가
/// 전부 같고 **판정 하나만** 다르다. 쪼개면 생성기·화면·보기 구성이 두 벌이
/// 되고, 둘을 같이 고치는 것을 잊는 날이 온다.
///
/// **[ClockQuestion]과 달리 `==`를 재정의하지 않는다.** `quiz_body.dart`가
/// 이 문제의 Key를 `identityHashCode`로 만들기 때문이다 — 값으로 같아지면
/// 단어가 우연히 겹친 다음 문제에서 노출 타이머가 다시 시작되지 않고,
/// 안 보여준 단어를 맞히라고 하게 된다. 아무 오류도 나지 않는다.
final class MemoryQuestion extends Question {
```

- [ ] **Step 7: Make `_sameWords` symmetric (리뷰에서 넘어온 것)**

지금 `_sameWords`는 `actual`의 중복만 막고 `expected`에 중복이 없다고 가정한다. `expected`에 중복이 있으면 **틀린 답을 정답으로 준다**: `expected = ['사과','사과','바다']`, `actual = ['사과','바다','연필']` → 길이 같고, `actual`에 중복 없고, `containsAll`은 참 → 정답. 보여준 적 없는 '연필'이 통과한다.

지금은 닿을 수 없다(`koreanNouns`는 20개가 다 다르고, 생성기가 섞은 뒤 `take`한다). 그런데 `MemoryQuestionGenerator`는 `words:`로 단어 은행을 주입받으므로 테스트가 중복 있는 은행을 넣으면 닿는다. 다중집합 비교로 바꾸면 대칭이 되고, `toSet()` 길이 비교라는 특수 처리가 계약에서 저절로 따라 나온다.

`lib/domain/grading/grade.dart`의 `_sameWords` **본문만** 바꾼다. doc comment는 그대로 맞는 말이라 손대지 않는다.

바꾸기 전:
```dart
bool _sameWords(List<String> expected, List<String> actual) {
  if (expected.length != actual.length) return false;

  final picked = actual.toSet();
  return picked.length == actual.length && picked.containsAll(expected);
}
```

바꾼 뒤:
```dart
bool _sameWords(List<String> expected, List<String> actual) {
  if (expected.length != actual.length) return false;

  // 다중집합으로 센다. 한쪽에만 중복이 있어도 걸러지고, 중복 거부가
  // 특수 처리가 아니라 계약에서 따라 나온다.
  final remaining = List<String>.of(expected);
  for (final word in actual) {
    if (!remaining.remove(word)) return false;
  }

  return true;
}
```

- [ ] **Step 8: Tighten two things in the grading test (리뷰에서 넘어온 것)**

(a) 이름이 겹친다. `test/domain/grading/grade_test.dart`에 `'순서까지 같으면 정답'`이 두 번 있다(`group('순서 기억')`과 `group('단어 기억 (순서 무관)')`). `--plain-name`으로 하나만 돌릴 수 없고, 순서 무관 쪽에서는 이름이 주장하는 바를 덜 말한다 — 그 테스트가 보는 것은 "순서를 안 보는 채점도 본 순서 그대로 고른 답을 받는다"다.

`group('단어 기억 (순서 무관)', ...)` **안쪽**의 것만 바꾼다. `group('순서 기억', ...)` 안의 같은 이름은 그대로 둔다.

바꾸기 전:
```dart
    test('순서까지 같으면 정답', () {
      expect(
        isCorrect(
            question, const SequenceAnswer(['사과', '의자', '바다', '연필', '구름'])),
        isTrue,
      );
    });
```

바꾼 뒤:
```dart
    test('본 순서 그대로 골라도 정답', () {
      expect(
        isCorrect(
            question, const SequenceAnswer(['사과', '의자', '바다', '연필', '구름'])),
        isTrue,
      );
    });
```

(b) 개수가 **많은** 경우가 안 덮여 있다. 화면은 정확히 다 고른 순간에만 제출하므로 지금은 닿지 않는다. 그런데 `_sameWords`의 doc comment가 "채점이 화면에 기대지 않는다"고 주장하고 있으니, 그 주장을 테스트가 받쳐야 한다.

`group('단어 기억 (순서 무관)', ...)` 안의 `test('개수가 모자라면 오답', ...)` 바로 뒤에 넣는다.

```dart
    test('개수가 많으면 오답', () {
      // 화면은 다 고른 순간 제출하므로 지금은 닿지 않는다. 채점이 화면의
      // 그 성질에 기대지 않는다는 것을 고정해 둔다.
      expect(
        isCorrect(
          question,
          const SequenceAnswer(['사과', '의자', '바다', '연필', '구름', '나무']),
        ),
        isFalse,
      );
    });
```

- [ ] **Step 9: Run both grading test files**

Run: `flutter test test/domain/grading/`
Expected: PASS — 31개 (`grade_test.dart` 16개 + `hint_test.dart` 15개)

- [ ] **Step 10: Run the whole suite and the analyzer**

Run: `flutter test`
Expected: `All tests passed!` — 97개

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 11: Commit**

두 커밋으로 나눈다 — 기능과 리뷰 뒤처리는 서로 다른 이유로 들어간 변경이다.

```bash
git add lib/domain/grading/hint.dart test/domain/grading/hint_test.dart
git commit -m "feat: 단어 기억하기 힌트에서 순서를 말하지 않는다"

git add lib/domain/models/answer.dart lib/domain/models/question.dart lib/domain/grading/grade.dart test/domain/grading/grade_test.dart
git commit -m "docs: ordered 분기 뒤 거짓이 된 설명을 고치고 _sameWords를 대칭으로"
```

---
## Task 3: 생성기가 `ordered`를 심는다

**Files:**
- Modify: `lib/domain/generators/memory_question_generator.dart`
- Test: `test/domain/generators/memory_question_generator_test.dart`

- [ ] **Step 1: Write the failing test**

`test/domain/generators/memory_question_generator_test.dart`의 마지막 테스트 뒤, `main`을 닫는 `}` 앞에 넣는다.

```dart
  test('기본은 순서를 묻는 문제다', () {
    for (final d in Difficulty.values) {
      expect(gen(d).next().ordered, isTrue, reason: '$d');
    }
  });

  test('ordered: false면 순서를 묻지 않는 문제를 낸다', () {
    final g = MemoryQuestionGenerator(
      difficulty: Difficulty.easy,
      ordered: false,
      random: Random(7),
    );

    for (var i = 0; i < 100; i++) {
      final q = g.next();

      // 순서만 빠진다 — 단어 수, 보기 수, 노출 시간은 그대로다.
      expect(q.ordered, isFalse);
      expect(q.words, hasLength(3));
      expect(q.options, hasLength(6));
      expect(q.exposure, const Duration(seconds: 10));
    }
  });
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/domain/generators/memory_question_generator_test.dart`
Expected: 컴파일 실패 — `No named parameter with the name 'ordered'`

- [ ] **Step 3: Pass the flag through**

`lib/domain/generators/memory_question_generator.dart`에서 클래스 docstring·생성자·필드·`next()`를 바꾼다.

바꾸기 전 (8~23행):
```dart
/// 단어를 외워 순서대로 고르는 문제.
///
/// 난이도는 **개수로만** 올린다(3 → 5 → 7). 노출 시간은 10초로 고정이다 —
/// 시간까지 줄이면 기억이 아니라 읽는 속도를 재게 된다.
class MemoryQuestionGenerator implements QuestionGenerator {
  MemoryQuestionGenerator({
    this.difficulty = Difficulty.normal,
    Random? random,
    List<String>? words,
  })  : _random = random ?? Random(),
        _bank = words ?? koreanNouns;

  final Difficulty difficulty;
  final Random _random;
  final List<String> _bank;
```

바꾼 뒤:
```dart
/// 단어를 외워 보기에서 고르는 문제.
///
/// 난이도는 **개수로만** 올린다(3 → 5 → 7). 노출 시간은 10초로 고정이다 —
/// 시간까지 줄이면 기억이 아니라 읽는 속도를 재게 된다.
///
/// [ordered]가 두 과제를 가른다. true면 '순서 기억하기', false면 '단어
/// 기억하기'다. 생성기를 둘로 두지 않는 이유는 **뽑는 방식이 완전히 같기**
/// 때문이다 — 순서를 묻는지는 채점과 안내 문구의 일이다.
class MemoryQuestionGenerator implements QuestionGenerator {
  MemoryQuestionGenerator({
    this.difficulty = Difficulty.normal,
    this.ordered = true,
    Random? random,
    List<String>? words,
  })  : _random = random ?? Random(),
        _bank = words ?? koreanNouns;

  final Difficulty difficulty;

  /// 순서까지 맞혀야 하는 문제를 낼지. 기본은 먼저 있던 과제(순서 기억하기)다.
  final bool ordered;

  final Random _random;
  final List<String> _bank;
```

그리고 `next()`의 반환문(49~53행)을 바꾼다.

바꾸기 전:
```dart
    return MemoryQuestion(
      words: words,
      options: options,
      exposure: exposure,
    );
```

바꾼 뒤:
```dart
    return MemoryQuestion(
      words: words,
      options: options,
      ordered: ordered,
      exposure: exposure,
    );
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/domain/generators/memory_question_generator_test.dart`
Expected: PASS — 7개

- [ ] **Step 5: Write down the no-duplicates invariant (Task 2 리뷰에서 넘어온 것)**

`words`에 같은 단어가 두 번 들어가면 **그 문제는 풀 수 없다.** 아무 오류도 나지 않는다:

| 자리 | 하는 일 |
|---|---|
| `memory_body.dart:70` | `if (_picked.contains(word)) return;` — 고른 단어를 또 못 고른다 |
| `memory_body.dart:130` | 고른 단어의 버튼을 `onPressed: null`로 끈다 |
| `grade.dart` `_sameWords` | 다중집합이라 `['사과','사과','바다']`는 '사과'를 **두 번** 골라야 정답 |

그래서 중복이 있는 문제는 화면에서 낼 수 있는 답이 영원히 오답이고, `QuizViewModel.submit`은 오답이면 같은 문제에 머문다 — 사람은 갇힌다.

지금은 닿지 않는다(`koreanNouns` 20개가 다 다르고, `next()`가 섞은 뒤 `take`한다). 그런데 `MemoryQuestionGenerator`는 `words:`로 은행을 주입받으므로 테스트나 나중의 커스텀 은행에서 닿는다 — Task 2의 회귀 테스트가 지나간 바로 그 문이다. **불변식이 어디에도 안 적혀 있는 것이 문제다.** 지키는 쪽과 기대는 쪽을 둘 다 적는다.

(a) 계약이 있는 자리. `lib/domain/models/question.dart`의 `words` doc에 한 문단을 더한다.

바꾸기 전:
```dart
  /// 외워야 할 단어. 난이도에 따라 3·5·7개다.
  ///
  /// [ordered]가 true면 **이 순서가 정답이다.** false면 순서는 보지 않고
  /// 같은 단어가 다 나왔는지만 본다.
  final List<String> words;
```

바꾼 뒤:
```dart
  /// 외워야 할 단어. 난이도에 따라 3·5·7개다.
  ///
  /// [ordered]가 true면 **이 순서가 정답이다.** false면 순서는 보지 않고
  /// 같은 단어가 다 나왔는지만 본다.
  ///
  /// **서로 달라야 한다.** 같은 단어가 두 번 들어가면 그 문제는 풀 수
  /// 없다 — 화면은 고른 단어를 또 고르지 못하게 막고, 채점은 두 번 고르기를
  /// 요구한다. 오류는 나지 않고 사람만 갇힌다.
  final List<String> words;
```

(b) 지키는 자리. `lib/domain/generators/memory_question_generator.dart`의 `next()` 안, `pool`을 만드는 줄의 주석을 늘린다.

바꾸기 전:
```dart
    final pool = List<String>.of(_bank)..shuffle(_random);
```

바꾼 뒤:
```dart
    // 은행을 섞어 앞에서 떼어 쓴다. 그래서 한 문제 안에 같은 단어가 두 번
    // 들어가지 않는다 — [MemoryQuestion.words]가 요구하는 것이고, 은행 자체에
    // 중복이 있으면 깨진다. `koreanNouns`는 20개가 다 다르다.
    final pool = List<String>.of(_bank)..shuffle(_random);
```

- [ ] **Step 6: Run the suite and the analyzer**

Run: `flutter test`
Expected: `All tests passed!` — 99개

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 7: Commit**

```bash
git add lib/domain/generators/memory_question_generator.dart test/domain/generators/memory_question_generator_test.dart
git commit -m "feat: 기억 문제 생성기가 순서 판정 여부를 받는다"

git add lib/domain/models/question.dart
git commit -m "docs: words가 서로 달라야 하는 이유를 적는다"
```

---
## Task 4: `QuizType.word` 추가와 팩토리 배선

이 태스크가 끝나면 **홈에 버튼이, 주소에 `/quiz/word`가 저절로 생긴다** — 홈은 `QuizType.values`를 돌고, 라우터는 `QuizType.name`으로 판별하기 때문이다. 둘 다 손대지 않는다.

**Files:**
- Modify: `lib/domain/models/quiz_type.dart`
- Modify: `lib/domain/generators/question_generator_factory.dart:28-41`
- Create: `test/domain/models/quiz_type_test.dart`
- Test: `test/domain/generators/question_generator_factory_test.dart`

- [ ] **Step 1: Write the failing tests**

`test/domain/models/quiz_type_test.dart`를 새로 만든다.

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/models/quiz_type.dart';

void main() {
  test('유형이 네 가지다', () {
    expect(QuizType.values, hasLength(4));
  });

  test('단어 기억하기가 있다', () {
    expect(QuizType.word.label, '단어 기억하기');
    // name이 주소에 그대로 들어간다 — /quiz/word
    expect(QuizType.word.name, 'word');
  });

  test('name이 서로 다르다 — 주소를 가른다', () {
    expect(QuizType.values.map((t) => t.name).toSet(), hasLength(4));
  });

  test('한글 이름이 서로 다르다 — 홈의 버튼 글자가 된다', () {
    // 겹치면 홈에서 어느 버튼인지 구별할 수 없고, 화면 테스트의
    // find.text도 둘을 집는다.
    expect(QuizType.values.map((t) => t.label).toSet(), hasLength(4));
  });
}
```

그리고 `test/domain/generators/question_generator_factory_test.dart`를 두 군데 고친다.

첫 테스트(12~17행)의 마지막 줄 뒤에 한 줄을 더한다.

바꾸기 전:
```dart
    expect(factory.create(QuizType.memory).next(), isA<MemoryQuestion>());
  });
```

바꾼 뒤:
```dart
    expect(factory.create(QuizType.memory).next(), isA<MemoryQuestion>());
    expect(factory.create(QuizType.word).next(), isA<MemoryQuestion>());
  });
```

그리고 `main`을 닫는 `}` 앞에 아래 세 테스트를 넣는다.

```dart
  test('순서 기억하기는 순서를 묻고, 단어 기억하기는 묻지 않는다', () {
    final memory = factory.create(QuizType.memory).next() as MemoryQuestion;
    final word = factory.create(QuizType.word).next() as MemoryQuestion;

    expect(memory.ordered, isTrue);
    expect(word.ordered, isFalse);
  });

  test('단어 기억하기도 난이도마다 단어 수가 다르다', () {
    const counts = {
      Difficulty.easy: 3,
      Difficulty.normal: 5,
      Difficulty.hard: 7,
    };

    for (final entry in counts.entries) {
      final q = factory.create(QuizType.word, difficulty: entry.key).next()
          as MemoryQuestion;

      expect(q.words, hasLength(entry.value), reason: '${entry.key}');
    }
  });

  test('단어 기억하기의 노출 시간도 10초다', () {
    final q = factory.create(QuizType.word, difficulty: Difficulty.hard).next()
        as MemoryQuestion;

    expect(q.exposure, const Duration(seconds: 10));
  });
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/models/quiz_type_test.dart test/domain/generators/question_generator_factory_test.dart`
Expected: 컴파일 실패 — `The getter 'word' isn't defined for the type 'QuizType'`

- [ ] **Step 3: Add the enum value**

`lib/domain/models/quiz_type.dart` 전체를 아래로 바꾼다.

```dart
/// 문제 유형. 라우트 파라미터로도 쓰이므로 [name]이 URL에 그대로 들어간다.
///
/// 선언 순서가 홈의 버튼 순서다. 기억 과제 둘을 붙여 둔 이유는 매일 같은
/// 자리를 누르는 사람 때문이다 — 비슷한 것이 떨어져 있으면 고를 때마다
/// 넷을 다시 읽는다.
enum QuizType {
  clock('시계 읽기'),
  arithmetic('덧셈과 뺄셈'),
  memory('순서 기억하기'),
  word('단어 기억하기');

  const QuizType(this.label);

  /// 화면에 보이는 한글 이름.
  final String label;
}
```

- [ ] **Step 4: Wire the factory**

`lib/domain/generators/question_generator_factory.dart`의 `switch`에 `QuizType.word` 분기를 더한다.

바꾸기 전 (37~41행):
```dart
        QuizType.memory => MemoryQuestionGenerator(
            difficulty: difficulty,
            random: _random,
          ),
      };
```

바꾼 뒤:
```dart
        QuizType.memory => MemoryQuestionGenerator(
            difficulty: difficulty,
            random: _random,
          ),

        // 같은 생성기다. 순서를 묻지 않는다는 것만 다르다.
        QuizType.word => MemoryQuestionGenerator(
            difficulty: difficulty,
            ordered: false,
            random: _random,
          ),
      };
```

- [ ] **Step 5: Run tests to verify they pass**

Run: `flutter test test/domain/models/quiz_type_test.dart test/domain/generators/question_generator_factory_test.dart`
Expected: PASS — 11개 (유형 4개 + 팩토리 7개)

- [ ] **Step 5b: Fix the now-false test name**

이 커밋이 들어가는 순간 `test/ui/home/home_screen_test.dart`의 `'유형 버튼 셋과 난이도 셋이 모두 보인다'`가 거짓이 된다 — 유형이 넷이다. 본문은 `QuizType.values`를 돌아서 새 버튼까지 저절로 검사하므로 기능은 멀쩡하지만, 이름이 한 커밋 동안 거짓으로 남는다. 같은 커밋에서 고친다(원래 Task 7에 있었다).

바꾸기 전:
```dart
  testWidgets('유형 버튼 셋과 난이도 셋이 모두 보인다', (tester) async {
```

바꾼 뒤:
```dart
  testWidgets('유형 버튼 넷과 난이도 셋이 모두 보인다', (tester) async {
```

- [ ] **Step 6: Run the whole suite**

Run: `flutter test`
Expected: `All tests passed!` — 119개. `home_screen_test.dart`의 `'유형 버튼 셋과 난이도 셋이 모두 보인다'`가 `QuizType.values`를 돌기 때문에 새 버튼까지 저절로 검사한다(이름은 Step 5b에서 고친다).

- [ ] **Step 7: Commit**

```bash
git add lib/domain/models/quiz_type.dart lib/domain/generators/question_generator_factory.dart test/domain/models/quiz_type_test.dart test/domain/generators/question_generator_factory_test.dart test/ui/home/home_screen_test.dart
git commit -m "feat: 단어 기억하기 유형 추가"
```

---

## Task 5: 노출을 먼저 끝내는 버튼

10초를 다 기다리게 하면 외우는 과제가 아니라 참는 과제가 된다. 노출 단계에 버튼을 하나 두고, 누르면 그 자리에서 입력 단계로 간다.

**타이머를 취소한다. 다만 위젯 테스트가 막아 주지는 않는다** — `dispose`가 이미 끊으므로 "A Timer is still pending"에 걸리지 않고, 끊지 않아 생기는 틱도 한 번뿐이다(`_remaining--` 뒤 `_remaining <= 0`에서 스스로 멈춘다). 막아 주는 것이 없으니 직접 끊고, 이유는 코드에만 적는다.

**버튼 자리가 이 태스크에서 가장 신경 쓸 것이다.** 단어 **아래**에 두면 보통(단어 5개)에서 800x600 기준 버튼 top이 **603px** — 화면 밖이다. `tap()`이 `would not hit test`로 거부한다. 쉬움은 484로 보이고 어려움은 749로 안 보인다. 간격을 32→24, 16→12로 좁혀도 보통은 571/603으로 여전히 안 닿는다. 그래서 **카운트다운 줄 바로 아래, 단어 위**에 둔다 — 단어 수와 무관하게 늘 보인다. 10초를 세는 동안 스크롤을 하게 만들면 이 버튼이 있는 이유가 없어진다.

위에 둬도 미리 누를 염려는 없다. "다 외웠어요"는 **외운 뒤에야** 뜻이 생기는 말이라, 읽기 전에는 누를 이유가 없다.

**Files:**
- Modify: `lib/ui/quiz/widgets/memory_body.dart`
- Modify: `lib/domain/models/question.dart` (Step 5c — Task 2가 넣은 문단을 사실에 맞게)
- Create: `test/ui/quiz/memory_body_test.dart`

- [ ] **Step 1: Write the failing test**

`test/ui/quiz/memory_body_test.dart`를 새로 만든다.

실제 테마를 끼운다(`AppTheme.lightTheme`). 끼우지 않으면 `FilledButton`이 Material 기본 ~40px로 그려져서, 이 저장소가 지키기로 한 64px 최소 높이도 버튼이 화면에 들어오는지도 테스트가 보지 못한다.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/models/answer.dart';
import 'package:just_study/domain/models/question.dart';
import 'package:just_study/ui/core/themes/theme.dart';
import 'package:just_study/ui/quiz/widgets/memory_body.dart';

const _words = ['사과', '의자', '바다'];
const _options = ['바다', '나무', '사과', '가방', '의자', '창문'];

/// 보통 난이도(단어 5개). 버튼이 화면에 들어오는지 보는 테스트가 쓴다 —
/// 단어가 3개면 아래에 둬도 보이기 때문에 3개로는 그 사고를 못 본다.
const _fiveWords = ['사과', '의자', '바다', '연필', '구름'];
const _fiveOptions = [
  '바다', '나무', '사과', '가방', '의자', '창문', '연필', '구름',
];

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
}
```

타이머 취소에는 테스트를 붙이지 않는다. `_memorizing`이 `_remaining > 0`이고 `_remaining`은 내려가기만 하므로 "노출로 돌아가지 않는다"는 어떤 구현에서도 참이고, 끊지 않아 생기는 한 번의 틱은 화면에 아무것도 남기지 않는다. `dispose`가 이미 끊으므로 프레임워크의 남은-타이머 검사도 걸리지 않는다. **이유는 `_finishExposure`의 doc comment에만 적는다.** 나중에 "이거 테스트가 없네" 하고 빈 테스트를 만들지 않도록 이 문단을 남긴다.

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/ui/quiz/memory_body_test.dart`
Expected: FAIL — `Expected: exactly one matching candidate / Actual: _TextFinder:<Found 0 widgets with text "다 외웠어요">`

- [ ] **Step 3: Add the skip transition and the button**

`lib/ui/quiz/widgets/memory_body.dart`에 네 군데를 더한다.

(a) 클래스 docstring(8~12행)을 바꾼다.

바꾸기 전:
```dart
/// 10초 노출 → 순서대로 탭.
///
/// 노출 단계와 입력 단계를 한 위젯에 둔 이유는 둘이 한 문제의 두 국면이고
/// 사이에 다른 화면이 끼면 안 되기 때문이다. 남은 시간을 숫자로 보여준다 —
/// 막대만 있으면 얼마나 남았는지 가늠하기 어렵다.
```

바꾼 뒤:
```dart
/// 10초 노출 → 보기에서 탭.
///
/// 노출 단계와 입력 단계를 한 위젯에 둔 이유는 둘이 한 문제의 두 국면이고
/// 사이에 다른 화면이 끼면 안 되기 때문이다. 남은 시간을 숫자로 보여준다 —
/// 막대만 있으면 얼마나 남았는지 가늠하기 어렵다.
///
/// 노출은 **먼저 끝낼 수 있다**([_finishExposure]). 다 외운 사람을 남은
/// 시간만큼 붙잡아 두면 외우는 과제가 아니라 참는 과제가 된다. 시간을
/// 줄이는 것과는 다르다 — 10초는 그대로고, 쓸지 말지를 본인이 고른다.
```

(b) `didUpdateWidget`에 `identical`인 이유를 적는다.

바꾸기 전:
```dart
  @override
  void didUpdateWidget(MemoryBody old) {
    super.didUpdateWidget(old);
    // 다음 문제가 오면 노출부터 다시 시작한다.
    if (!identical(old.question, widget.question)) {
```

바꾼 뒤:
```dart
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
```

(c) `_startExposure` 메서드 뒤에 `_finishExposure`를 넣는다.

```dart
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
```

(d) `_buildExposure`에서 **카운트다운 줄 바로 아래**에 버튼을 넣는다. 단어 아래가 아니다 — 위 머리말의 측정값을 보라.

바꾸기 전:
```dart
  Widget _buildExposure(BuildContext context) {
    return Column(
      children: [
        Text(
          '$_remaining초 동안 외워 주세요',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 32),
        for (final word in widget.question.words) ...[
```

바꾼 뒤:
```dart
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
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/ui/quiz/memory_body_test.dart`
Expected: PASS — 3개

- [ ] **Step 5: Pin the two things the tests above still miss**

(a) **노출 재시작.** `test/ui/quiz/memory_body_test.dart`의 `main`을 닫는 `}` 앞에 넣는다.

```dart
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
```

(b) **버튼이 화면 안에 있는지.** 같은 자리에 이어서 넣는다. 이것이 없으면 버튼을 단어 아래로 옮기는 변경이 초록으로 통과한다 — 테스트 하네스의 단어가 3개라서다.

```dart
  testWidgets('보통 난이도에서도 스크롤 없이 버튼을 누를 수 있다', (tester) async {
    // 단어 5개가 기본 난이도다. 버튼을 단어 아래에 두면 여기서 top이
    // 603px가 되어 화면(600) 밖으로 나가고, tap이 would not hit test로
    // 거부한다. 10초를 세는 동안 스크롤을 하게 만들면 안 된다.
    await tester.pumpWidget(_app(words: _fiveWords, options: _fiveOptions));

    final button = find.widgetWithText(FilledButton, '다 외웠어요');
    expect(tester.getBottomRight(button).dy, lessThan(600),
        reason: '버튼이 화면 밖이면 10초 안에 누를 수 없다');

    // ensureVisible을 부르지 않는다 — 스크롤 없이 닿아야 하는 것이 요점이다.
    await tester.tap(button);
    await tester.pump();

    expect(find.text('본 순서대로 눌러 주세요'), findsOneWidget);
  });
```

(c) **Task 2가 넣은 문단을 사실에 맞게 고친다.** Task 2 리뷰가 그 문단이 실제보다 세게 말한다는 것을 잡았다. 노출 재시작은 다리가 **셋**이다 — 모델이 `==`를 안 가진 것, `quiz_body.dart:87`의 `identityHashCode` Key, `memory_body.dart`의 `identical`. `==`를 넣고 Key만 `ValueKey(q)`로 바꿔도 `didUpdateWidget`에 서로 다른 인스턴스가 들어오므로 `identical`이 false이고 노출은 **다시 시작된다.** 사고가 나려면 `identical`을 `!=`로 "정리"하는 세 번째 편집이 필요하다.

`lib/domain/models/question.dart`에서 바꾼다.

바꾸기 전:
```dart
/// **[ClockQuestion]과 달리 `==`를 재정의하지 않는다.** `quiz_body.dart`가
/// 이 문제의 Key를 `identityHashCode`로 만들기 때문이다 — 값으로 같아지면
/// 단어가 우연히 겹친 다음 문제에서 노출 타이머가 다시 시작되지 않고,
/// 안 보여준 단어를 맞히라고 하게 된다. 아무 오류도 나지 않는다.
```

바꾼 뒤:
```dart
/// **[ClockQuestion]과 달리 `==`를 재정의하지 않는다.** 노출 타이머를 다시
/// 시작시키는 판단이 전부 **인스턴스 같음**에 걸려 있다 — `quiz_body.dart`의
/// Key(`identityHashCode`)와 `memory_body.dart`의 `didUpdateWidget`
/// (`identical`). 셋이 다 값 비교로 바뀌어야 사고가 나므로 한 번에
/// 무너지지는 않지만, 마지막 한 걸음이 아무것도 안 바꾸는 "정리"처럼
/// 보인다는 것이 문제다. 무너지면 단어가 우연히 겹친 다음 문제에서 노출이
/// 건너뛰어지고, 안 보여준 단어를 맞히라고 하게 된다. 아무 오류도 나지
/// 않는다 — `memory_body_test.dart`의 '단어가 같은 다음 문제' 테스트가
/// 그것을 잡는다.
```

- [ ] **Step 6: Run the tests and the analyzer**

Run: `flutter test test/ui/quiz/memory_body_test.dart`
Expected: PASS — 5개

Run: `flutter test`
Expected: `All tests passed!` — 105개

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 7: Confirm the two new tests have teeth**

둘 다 실제로 무언가를 보는지 확인한다. **한 번에 하나씩** 깨고, 확인한 뒤 되돌린다.

(a) 노출 재시작. `didUpdateWidget`에서 `_startExposure();` 한 줄을 **잠깐** 지운다.

Run: `flutter test test/ui/quiz/memory_body_test.dart`
Expected: FAIL — `'단어가 같은 다음 문제가 와도 노출이 다시 시작된다'`가 `9초 동안 외워 주세요`를 못 찾는다 (`Found 0 widgets`).

(`identical`을 `!=`로 바꿔 보는 것으로는 확인할 수 없다 — `MemoryQuestion`에 `==`가 없으니 `!=`가 곧 인스턴스 비교이고, 그 편집은 오늘 아무것도 바꾸지 않는다. Step 3(b)의 주석이 말하는 그대로다.)

되돌리고 `git diff`가 깨끗한지 확인한다.

(b) 버튼 자리. `_buildExposure`에서 `FilledButton` 블록을 **잠깐** 단어 `for` 루프 **뒤**로 옮긴다.

Run: `flutter test test/ui/quiz/memory_body_test.dart`
Expected: FAIL — `'보통 난이도에서도 스크롤 없이 버튼을 누를 수 있다'`가 `600`보다 작아야 할 값이 그렇지 않다고 한다.

되돌리고 `git diff`가 깨끗한지 확인한다.

어느 쪽이든 **통과해 버리면 거기서 멈추고 보고한다** — 테스트가 아무것도 안 보고 있다는 뜻이다.

- [ ] **Step 8: Commit**

```bash
git add lib/ui/quiz/widgets/memory_body.dart test/ui/quiz/memory_body_test.dart
git commit -m "feat: 노출이 끝나기 전에 바로 풀 수 있는 버튼"

git add lib/domain/models/question.dart
git commit -m "docs: 노출 재시작이 걸려 있는 세 자리를 모두 적는다"
```

### 실제로 들어간 것 (Task 5 실행 기록)

위 단계대로 하다가 두 가지가 드러나 바뀌었다. 코드의 최종 모습은 저장소를 보라(`5ea18a7`).

**1. 버튼을 단어 위에 한 줄로 두니 이번엔 마지막 단어가 밀렸다.** 실측(실제 `QuizScreen`, 800x600, 보통 5단어):

| | 마지막 단어 bottom |
|---|---|
| Task 5 전 | 571 — 들어온다 |
| 버튼을 단어 위 한 줄로 | **651 — 밀려난다** |
| 카운트다운과 나란히(`Wrap`) | **586 — 들어온다** |

버튼이 차지한 80px(16 + 64 + 32, 원래 32를 대체)이 그대로 단어를 밀어낸 것이다. 그래서 카운트다운 줄과 버튼을 `Wrap`에 나란히 넣는다. `Row`가 아닌 이유는 좁은 화면이다 — 360px 폭에서는 둘이 한 줄에 안 들어가고, `Wrap`은 그때 버튼을 아래로 내린다(실측: 360x844에서 세로로 쌓이고 넘침 없음).

**2. `Size.fromHeight(64)`는 폭이 무한이다.** 테마의 `FilledButtonTheme`이 그것을 쓰므로, `Wrap` 안에서도 버튼이 줄 전체를 차지해 나란히 서지 않았다(실측 631 — 여전히 밀림). 이 버튼에만 `minimumSize: const Size(0, 64)`를 준다 — 같은 파일의 `OutlinedButton.styleFrom(minimumSize: Size(140, 64))`와 같은 처리다. 높이 64는 그대로 지킨다.

테스트는 6개다(계획의 5개 + 마지막 단어가 화면에 들어오는지 보는 1개). 그 6번째가 없으면 1번 사고가 초록으로 통과한다.

**어려움(7단어)은 여전히 넘친다** — Task 5 전에도 717로 넘쳤고 지금은 732다. 이 태스크가 만든 것이 아니라서 건드리지 않았다. 고치려면 단어를 `Wrap`으로 두 열에 놓는 설계 변경이고, 그건 따로 볼 일이다.

---
## Task 6: `ordered`에 따라 갈리는 안내 문구

'본 순서대로 눌러 주세요'와 화살표(`→`)는 순서가 채점된다고 말한다. 순서를 보지 않는 과제에서 그대로 쓰면, 맞게 고른 사람이 지우고 다시 누른다.

**Files:**
- Modify: `lib/ui/quiz/widgets/memory_body.dart` (`_buildInput`과 그 위의 getter 두 개)
- Test: `test/ui/quiz/memory_body_test.dart`

- [ ] **Step 1: Write the failing test**

`test/ui/quiz/memory_body_test.dart`의 `main`을 닫는 `}` 앞에 아래를 넣는다.

```dart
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/ui/quiz/memory_body_test.dart`
Expected: FAIL — `'본 단어를 모두 눌러 주세요'`를 못 찾고, `'사과  ·  바다'`도 못 찾는다 (`사과  →  바다`가 떠 있다)

- [ ] **Step 3: Branch the copy**

`lib/ui/quiz/widgets/memory_body.dart`에 getter 두 개를 더하고 `_buildInput`에서 쓴다.

(a) `build` 메서드 바로 앞(`_undo` 뒤)에 넣는다.

```dart
  /// 입력 단계의 안내 문구.
  String get _prompt => widget.question.ordered
      ? '본 순서대로 눌러 주세요'
      : '본 단어를 모두 눌러 주세요';

  /// 고른 단어를 잇는 기호.
  ///
  /// 순서를 묻지 않는 과제에서 화살표를 쓰면 순서가 채점된다고 읽힌다 —
  /// 맞게 고른 사람이 지우고 다시 누르게 된다.
  String get _joiner => widget.question.ordered ? '  →  ' : '  ·  ';
```

(b) `_buildInput`의 첫 두 `Text`를 바꾼다.

바꾸기 전:
```dart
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
```

바꾼 뒤:
```dart
        Text(
          _prompt,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        Text(
          _picked.isEmpty ? '—' : _picked.join(_joiner),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
        ),
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/ui/quiz/memory_body_test.dart`
Expected: PASS — 10개 (Task 5의 6개 + 새 4개)

Run: `flutter test`
Expected: `All tests passed!` — 109개

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 5: Commit**

```bash
git add lib/ui/quiz/widgets/memory_body.dart test/ui/quiz/memory_body_test.dart
git commit -m "feat: 순서를 묻지 않는 과제의 안내 문구와 기호"
```

---

## Task 6b: 고른 단어를 다시 눌러 빼기 (Task 6 리뷰에서 넘어온 것)

'하나 지우기'는 **LIFO**다(`_picked.removeLast()`). 그리고 그것이 유일한 수정 수단이다 — `_pick`이 `_picked.contains(word)`에서 바로 돌아오고, 그 버튼은 `onPressed: null`로 꺼져 있어서 고른 단어를 다시 눌러 뺄 길이 없다.

순서를 묻는 과제에서는 그게 맞다. 고른 것이 순서열이라 중간을 빼면 뒤가 밀린다.

**순서를 묻지 않는 과제에서는 틀렸다.** 사용자 머릿속에 순서가 없다. 어려움(7개)에서 두 번째 선택을 잘못했는데 여섯 번째에서 알아차리면, '하나 지우기'를 **다섯 번** 눌러 맞게 고른 네 개를 지우고 다시 넣어야 한다. 이 앱에서 가장 비싼 상호작용이고, 그것을 가장 견디기 어려운 사람에게 물린다. Task 6이 "순서를 묻지 않습니다"를 화면에 약속한 자리라서, 여기서 갚는다.

**Files:**
- Modify: `lib/ui/quiz/widgets/memory_body.dart`
- Test: `test/ui/quiz/memory_body_test.dart`

- [ ] **Step 1: Write the failing tests**

`main`을 닫는 `}` 앞에 넣는다.

```dart
  /// `word` 버튼이 지금 눌릴 수 있는지.
  bool _enabled(WidgetTester tester, String word) =>
      tester
          .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, word))
          .onPressed !=
      null;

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

    expect(find.text('바다'), findsWidgets);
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
```

`_background` 헬퍼도 함께 넣는다. 고른 버튼에 배경색이 들어갔는지만 본다.

```dart
  /// `word` 버튼에 칠해진 배경색. 안 칠했으면 null.
  Color? _background(WidgetTester tester, String word) => tester
      .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, word))
      .style
      ?.backgroundColor
      ?.resolve(const <WidgetState>{});
```

(Flutter 3.41에서 `WidgetState`다. `MaterialState`로 써야 컴파일되면 그렇게 쓰고 **보고하라.**)

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/ui/quiz/memory_body_test.dart`
Expected: FAIL — 첫 테스트가 `'사과  ·  바다'`가 사라지지 않는다고 하고(다시 눌러도 안 빠진다), 셋째가 `_enabled`를 false로 받는다.

두 번째 테스트(`순서를 묻는 과제에서는…`)는 **지금도 통과한다.** 그것이 요점이다 — 순서 있는 쪽은 바뀌지 않아야 한다.

- [ ] **Step 3: Allow unpicking when order does not matter**

(a) `_canUnpick` getter를 `_prompt` 앞에 넣는다.

```dart
  /// 고른 단어를 다시 눌러 뺄 수 있는가.
  ///
  /// 순서를 묻지 않는 과제에서만 그렇다. 순서를 묻는 과제는 고른 것이
  /// 순서열이라 중간을 빼면 뒤가 밀리고, 그러면 '하나 지우기'와 뜻이 겹쳐
  /// 어느 쪽이 무엇을 하는지 알 수 없게 된다.
  bool get _canUnpick => !widget.question.ordered;
```

(b) `_pick`을 바꾼다. 이름은 그대로 두되, 이미 고른 단어를 받았을 때 빼는 길을 연다.

바꾸기 전:
```dart
  void _pick(String word) {
    if (_picked.contains(word)) return;
```

바꾼 뒤:
```dart
  void _pick(String word) {
    if (_picked.contains(word)) {
      // 순서를 묻지 않는 과제에서는 다시 누르면 빠진다. '하나 지우기'는
      // 마지막 것만 지우므로, 가운데를 잘못 고른 사람이 맞게 고른 것까지
      // 지우고 다시 넣어야 했다.
      if (_canUnpick) setState(() => _picked.remove(word));
      return;
    }
```

(c) 보기 버튼이 고른 뒤에도 눌리게 하고, 고른 것은 색으로 구별한다.

바꾸기 전:
```dart
            for (final word in widget.question.options)
              OutlinedButton(
                onPressed: _picked.contains(word) ? null : () => _pick(word),
                style:
                    OutlinedButton.styleFrom(minimumSize: const Size(140, 64)),
                child: Text(word, style: const TextStyle(fontSize: 24)),
              ),
```

바꾼 뒤:
```dart
            for (final word in widget.question.options)
              OutlinedButton(
                // 순서를 묻지 않으면 고른 뒤에도 눌린다 — 그게 빼는 길이다.
                onPressed: _picked.contains(word) && !_canUnpick
                    ? null
                    : () => _pick(word),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(140, 64),
                  // 꺼지지 않으니 회색으로 구별되지 않는다. 고른 것에 색을
                  // 채워 무엇을 골랐는지 버튼만 봐도 알 수 있게 한다.
                  backgroundColor: _picked.contains(word) && _canUnpick
                      ? Theme.of(context).colorScheme.secondaryContainer
                      : null,
                  foregroundColor: _picked.contains(word) && _canUnpick
                      ? Theme.of(context).colorScheme.onSecondaryContainer
                      : null,
                ),
                child: Text(word, style: const TextStyle(fontSize: 24)),
              ),
```

`secondaryContainer`/`onSecondaryContainer`를 쓰는 이유는 Material이 그 둘의 명도 대비를 보장하기 때문이다 — 직접 색을 고르면 `difficulty_color_test.dart`가 지키는 AA 기준을 따로 검사해야 한다.

- [ ] **Step 4: Run the tests and the analyzer**

Run: `flutter test test/ui/quiz/memory_body_test.dart`
Expected: PASS — 13개 (Task 6의 10개 + 새 3개)

Run: `flutter test`
Expected: `All tests passed!` — 112개

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 5: Teeth check**

`_canUnpick`을 `false` 고정으로 **잠깐** 바꾼다.

Run: `flutter test test/ui/quiz/memory_body_test.dart`
Expected: FAIL — `'순서를 묻지 않으면 고른 단어를 다시 눌러 뺀다'`와 `'…색으로 구별된다'`가 실패하고, `'순서를 묻는 과제에서는…'`은 **통과한다.**

그다음 `true` 고정으로 바꾼다.
Expected: FAIL — 이번에는 `'순서를 묻는 과제에서는 고른 단어가 꺼진 채로 남는다'`가 실패한다.

양쪽이 다 실패해야 분기가 실제로 걸려 있는 것이다. 되돌리고 `git diff`를 확인한다.

- [ ] **Step 6: Commit**

```bash
git add lib/ui/quiz/widgets/memory_body.dart test/ui/quiz/memory_body_test.dart
git commit -m "feat: 순서를 묻지 않는 과제에서 고른 단어를 다시 눌러 뺀다"
```

---

## Task 7: 홈에서 시작해 주소까지 이어지는지

유형을 하나 늘렸는데 홈·라우터를 고치지 않았다. 그게 의도대로 동작하는지 끝에서 확인한다.

**Files:**
- Test: `test/ui/home/home_screen_test.dart`

- [ ] **Step 1: Write the failing test**

`main`을 닫는 `}` 앞에 넣는다. (첫 테스트의 이름 수정은 Task 4로 옮겼다 — 거짓인 채로 커밋이 하나라도 지나가지 않게.)

```dart
  testWidgets('단어 기억하기를 누르면 그 주소로 간다', (tester) async {
    final h = harness();
    await tester.pumpWidget(h.app);

    await tester.tap(find.text(Difficulty.easy.label));
    await tester.pump();
    await tester.ensureVisible(find.text(QuizType.word.label));
    await tester.pump();
    await tester.tap(find.text(QuizType.word.label));
    await tester.pumpAndSettle();

    expect(h.visited.single, '/quiz/word?level=easy');
  });

  testWidgets('순서 기억하기와 단어 기억하기가 서로 다른 주소로 간다', (tester) async {
    // 둘이 같은 문제 클래스를 쓰므로, 주소가 겹치면 조용히 한 과제가 된다.
    // 한쪽만 눌러서는 이것을 못 본다 — 둘 다 눌러 주소를 **비교**해야 한다.
    final a = harness();
    await tester.pumpWidget(a.app);
    await tester.tap(find.text(QuizType.memory.label));
    await tester.pumpAndSettle();

    final b = harness();
    await tester.pumpWidget(b.app);
    await tester.ensureVisible(find.text(QuizType.word.label));
    await tester.pump();
    await tester.tap(find.text(QuizType.word.label));
    await tester.pumpAndSettle();

    expect(a.visited.single, '/quiz/memory?level=normal');
    expect(b.visited.single, '/quiz/word?level=normal');
    expect(a.visited.single, isNot(b.visited.single));
  });
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/ui/home/home_screen_test.dart`
Expected: 처음 돌리면 **통과한다** — 홈이 `QuizType.values`를 돌고 라우터가 `QuizType.name`으로 조립하기 때문이다. 그것이 이 태스크에서 확인하려던 사실이다. 통과하지 않으면 거기서 멈추고, 홈이나 `Routes.quizOf`가 유형을 손으로 적고 있는지 본다.

- [ ] **Step 3: Run the whole suite**

Run: `flutter test`
Expected: `All tests passed!` — 121개

- [ ] **Step 4: Run the analyzer**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 5: Commit**

```bash
git add test/ui/home/home_screen_test.dart
git commit -m "test: 홈에서 단어 기억하기 주소까지 이어지는지 본다"
```

---

## Task 8: README 갱신

README가 이 앱의 설명 문서다. 과제가 셋이라고 적혀 있고, 노출 시간이 고정이라고만 적혀 있다.

**Files:**
- Modify: `README.md`

- [ ] **Step 1: Fix the task table**

바꾸기 전:
```markdown
### 과제 세 종류

| 과제 | 내용 |
|---|---|
| **시계 읽기** | 아날로그 시계를 그리고 시·분을 입력 |
| **덧셈과 뺄셈** | 5지선다. 보기는 오름차순(숫자가 뒤섞이면 고르기 전에 훑는 부담이 생깁니다) |
| **순서 기억하기** | 단어를 10초 보여준 뒤 보기에서 순서대로 탭. 타이핑 부담이 없습니다 |
```

바꾼 뒤:
```markdown
### 과제 네 종류

| 과제 | 내용 |
|---|---|
| **시계 읽기** | 아날로그 시계를 그리고 시·분을 입력 |
| **덧셈과 뺄셈** | 5지선다. 보기는 오름차순(숫자가 뒤섞이면 고르기 전에 훑는 부담이 생깁니다) |
| **순서 기억하기** | 단어를 10초 보여준 뒤 보기에서 **순서대로** 탭. 타이핑 부담이 없습니다 |
| **단어 기억하기** | 같은 노출 뒤 본 단어를 **모두** 탭. 순서는 보지 않습니다 |

기억 과제를 둘로 나눈 이유는 둘이 서로 다른 일이기 때문입니다. 단어를 떠올리는 것과 순서를 함께 붙잡아 두는 것은 같이 무너지지 않습니다 — 단어는 다 나오는데 순서만 엉키는 날이 있고, 그때 "순서 기억하기를 못 했다"는 기록은 무엇이 어려웠는지를 가립니다.
```

- [ ] **Step 2: Fix the difficulty table and the exposure note**

바꾸기 전:
```markdown
| 기억 | 단어 3개 | 단어 5개 | 단어 7개 |

노출 시간은 10초로 고정입니다. 시간까지 줄이면 기억이 아니라 읽는 속도를 재게 됩니다.
```

바꾼 뒤:
```markdown
| 기억(순서·단어) | 단어 3개 | 단어 5개 | 단어 7개 |

노출 시간은 10초로 고정입니다. 시간까지 줄이면 기억이 아니라 읽는 속도를 재게 됩니다.

**다만 10초를 다 쓸 필요는 없습니다.** 노출 화면의 "다 외웠어요"를 누르면 그 자리에서 문제로 넘어갑니다. 다 외운 사람을 남은 시간만큼 붙잡아 두면 외우는 과제가 아니라 참는 과제가 되기 때문입니다. 시간을 줄이는 것과는 다릅니다 — 10초는 그대로 있고, 쓸지 말지를 본인이 고릅니다.
```

- [ ] **Step 3: Fix the hint section**

바꾸기 전:
```markdown
시를 먼저 잡습니다. 분을 고쳐 봐야 시가 틀린 채로는 정답이 안 됩니다.
```

바꾼 뒤:
```markdown
시를 먼저 잡습니다. 분을 고쳐 봐야 시가 틀린 채로는 정답이 안 됩니다.

기억 과제의 힌트도 갈립니다. 순서 기억하기는 "첫 번째 단어는 …"이라고 하고, 단어 기억하기는 "단어 하나는 …"이라고 합니다. 순서를 보지 않는 과제에 "첫 번째"라고 말하면 순서가 채점된다고 읽히고, 맞게 고른 사람이 지우고 다시 누르게 됩니다.
```

- [ ] **Step 4: Fix the counts**

Run: `flutter test 2>&1 | tail -1` 와 `find lib -name '*.dart' | wc -l`
Expected: `All tests passed!` 직전 줄의 `+121`, 그리고 `32`

(`lib`에 새 파일을 만들지 않았으므로 32는 그대로여야 한다. 121가 아니면 아래 두 군데에 실제로 나온 숫자를 적는다.)

바꾸기 전:
```markdown
`lib` 32파일, 테스트 **89개**.
```

바꾼 뒤:
```markdown
`lib` 32파일, 테스트 **121개**.
```

바꾸기 전:
```markdown
flutter test              # 89개
```

바꾼 뒤:
```markdown
flutter test              # 121개
```

- [ ] **Step 5: Add a note on why there is no new class**

"### `domain/`은 Flutter를 import하지 않습니다" 섹션 바로 앞에 아래를 넣는다.

```markdown
### 과제를 늘렸는데 파일이 하나도 안 늘었습니다

'단어 기억하기'는 `MemoryQuestion`에 `ordered` 플래그 하나로 들어갔습니다. `ClockQuestion.showMeridiem`과 같은 모양입니다 — 노출 시간, 보기 개수, 오답 구성, 난이도별 단어 수가 전부 같고 **판정 하나만** 다릅니다.

클래스와 생성기를 따로 두는 쪽이 처음에는 깔끔해 보입니다. 그런데 그러면 뽑는 코드가 두 벌이 되고, 단어 은행을 고치거나 오답 개수를 바꿀 때 둘 다 고쳐야 합니다. 둘 중 하나를 잊는 날이 오고, 그때 두 과제의 난이도가 조용히 달라집니다.

| | 공유 | 갈림 |
|---|---|---|
| 생성 | 단어 뽑기 · 오답 3개 · 노출 10초 · 3·5·7개 | `ordered` |
| 채점 | — | 순서 비교 / 집합 비교 |
| 화면 | 노출 · 보기 · 하나 지우기 · 다 외웠어요 | 안내 문구 · 잇는 기호 |

화면도 `MemoryBody` 하나입니다. 순서를 묻지 않을 때는 안내가 "본 단어를 모두 눌러 주세요"가 되고, 고른 단어를 잇는 기호가 `→`에서 `·`로 바뀝니다. 화살표를 그대로 두면 순서가 채점된다고 읽힙니다.
```

- [ ] **Step 6: Commit**

```bash
git add README.md
git commit -m "docs: 단어 기억하기와 노출 건너뛰기를 README에 반영"
```

---

## Task 9: 전체 검증

**Files:** 없음 (확인만 한다)

- [ ] **Step 1: Run the full suite**

Run: `flutter test`
Expected: `All tests passed!` — 121개

- [ ] **Step 2: Run the analyzer**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 3: Confirm the architecture rules still hold**

Run: `flutter test test/architecture/layer_rule_test.dart`
Expected: PASS — 6개. 특히 `'생성기 구현체 이름을 아는 파일은 팩토리와 자기 자신뿐이다'`가 초록이어야 한다. `MemoryQuestionGenerator`라는 이름이 `lib/` 안에서 팩토리와 자기 파일 밖으로 새지 않았다는 뜻이다.

- [ ] **Step 4: Confirm no new lib file appeared**

Run: `find lib -name '*.dart' | wc -l`
Expected: `32`

- [ ] **Step 5: Check it by hand in the browser**

Run: `flutter run -d chrome`

손으로 볼 것:
1. 홈에 버튼이 네 개 — 시계 읽기 · 덧셈과 뺄셈 · 순서 기억하기 · 단어 기억하기
2. **쉬움**에서 단어 기억하기 → 단어 3개, 보기 6개
3. 노출 화면의 "다 외웠어요"를 누르면 바로 보기가 나온다
4. 보기를 **본 순서와 다르게** 눌러도 단어가 다 맞으면 넘어간다
5. 주소가 `/quiz/word?level=easy`이고, 새로고침해도 쉬움이 유지된다
6. **어려움**에서 순서 기억하기 → 단어 7개, 순서를 바꿔 누르면 "다시 한 번 해보세요"
7. 틀린 뒤 "힌트 보기" — 순서 기억하기는 "첫 번째 단어는", 단어 기억하기는 "본 단어 중 하나는"
8. **단어 기억하기 입력 화면**이 "본 단어를 모두 눌러 주세요"라고 말하고, 고른 단어가 `·`로 이어지며 **화살표가 없다**. 글꼴을 번들하지 않으므로 `·`가 제대로 그려지는지는 실제 브라우저에서만 확인된다 — **어려움에서도** 보라(단어 7개가 이어지면 줄이 넘어간다)
9. 노출 화면의 "다 외웠어요"가 쉬움·보통·어려움 **모두에서** 스크롤 없이 보인다

- [ ] **Step 6: Commit if anything was touched**

손으로 보다가 고친 것이 있으면 커밋한다.

`docs/superpowers/`가 untracked로 남아 있다 — 이 계획서다. **커밋한다.** 저장소에 이미 `docs/`가 있고, 무엇을 왜 이렇게 했는지가 가장 많이 적힌 문서다.

```bash
git status
git add docs/superpowers/
git commit -m "docs: 단어 기억하기·노출 건너뛰기 구현 계획"
```

---

## 범위에서 뺀 것

- **`docs/images/*.png` 갱신** — 홈 스크린샷 셋(`home-easy` 등)에 네 번째 버튼이 없고, `memory-dark.png`에는 "다 외웠어요"가 없습니다. 스크린샷은 실제 브라우저에서 찍어야 해서 이 계획에 넣지 않았습니다. README 글은 모두 맞춰 두었습니다.
- **`QuizType.memory`의 이름·레이블 변경** — 요청에 '순서대로 기억하기'라고 적혀 있지만 현재 레이블은 '순서 기억하기'입니다. 바꾸면 README·스크린샷·북마크된 `/quiz/memory`가 함께 움직여야 해서 그대로 두었습니다. 레이블만 바꾸고 싶으면 `lib/domain/models/quiz_type.dart` 한 줄이고, `name`('memory', 주소에 들어가는 값)은 건드리지 않아도 됩니다.
- **난이도별 노출 시간 조절** — 10초 고정이라는 기존 결정을 유지했습니다. 건너뛰기 버튼이 "시간이 남는다"는 문제를 사람 쪽에서 풀어 줍니다.
