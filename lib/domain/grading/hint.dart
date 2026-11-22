import '../models/answer.dart';
import '../models/question.dart';

/// 틀린 뒤에만 보여주는 도움말.
///
/// 답을 알려주지 않는다 — 푸는 방법만 말한다. 기억하기 두 과제만 단어
/// 하나를 주는데, 그건 방법을 설명할 수 없는 과제라서다.
///
/// [lastAnswer]를 받는 이유는 **무엇을 틀렸는지에 따라 할 말이 다르기**
/// 때문이다. 시를 잘못 읽은 사람과 분을 잘못 읽은 사람에게 같은 문구를
/// 주면, 이미 맞힌 쪽을 다시 들여다보게 만든다.
String hintFor(Question question, [Answer? lastAnswer]) => switch (question) {
      ClockQuestion q => _clockHint(q, lastAnswer),
      ArithmeticQuestion(isAddition: true) =>
        '일의 자리끼리 먼저 더해 보세요. 그다음 십의 자리를 더합니다.',
      ArithmeticQuestion() =>
        '일의 자리끼리 먼저 빼 보세요. 모자라면 십의 자리에서 10을 빌려 옵니다.',
      // 순서를 보지 않는 과제에 "첫 번째"라고 말하면, 고른 순서가 채점된다고
      // 읽힌다 — 맞게 고른 사람이 지우고 다시 누르게 된다.
      MemoryQuestion(ordered: true, :final words) =>
        '첫 번째 단어는 "${words.first}"입니다.',
      MemoryQuestion(:final words) => '본 단어 중 하나는 "${words.first}"입니다.',
      ColorQuestion q => _colorHint(q, lastAnswer),
    };

/// 색깔 고르기 힌트.
///
/// 이 과제의 오답은 거의 한 가지다 — 눈이 먼저 간 글자 색을 고르는 것.
/// 그 사람에게 "읽은 낱말을 고르세요"라고만 하면 자기가 무엇을 했는지
/// 모른 채 같은 실수를 반복한다. 무엇에 끌렸는지를 먼저 말해 준다.
String _colorHint(ColorQuestion q, Answer? last) {
  final pickedInk = last is ChoiceAnswer &&
      last.index >= 0 &&
      last.index < q.choices.length &&
      q.choices[last.index] == q.ink;

  if (pickedInk) {
    return '글자 색에 끌리셨습니다. 글자가 무슨 색으로 쓰였는지는 보지 마시고, '
        '읽은 낱말이 말하는 색을 고르세요.';
  }

  return '글자에 칠해진 색은 답과 상관이 없습니다. 읽은 낱말이 말하는 색을 '
      '고르면 됩니다.';
}

/// 시계 힌트. 틀린 자리를 먼저 찾고 거기에 맞는 말을 한다.
///
/// 순서가 중요하다 — 시가 틀렸으면 시부터 잡는다. 분을 먼저 고쳐 봐야
/// 시가 틀린 채로는 정답이 되지 않는다.
String _clockHint(ClockQuestion q, Answer? last) {
  if (last is! ClockAnswer) {
    return '짧은바늘은 몇 시, 긴바늘은 몇 분인지 가리킵니다. 긴바늘은 한 칸에 5분씩 셉니다.';
  }

  if (last.hour != q.hour24) {
    // 바늘은 제대로 읽었는데 오전·오후만 놓친 경우. 읽는 법이 아니라
    // 변환을 짚어야 한다.
    //
    // 쉬움에서는 이 분기를 타지 않는다([showMeridiem]이 false) —
    // 12를 더하라는 말이 나오는 순간 쉬움이 쉬움이 아니게 된다.
    if (q.showMeridiem && last.hour % 12 == q.hour24 % 12) {
      return q.isAfternoon
          ? '지금은 오후입니다. 시계에 보이는 숫자에 12를 더해 주세요.'
          : '지금은 오전입니다. 시계에 보이는 숫자를 그대로 적으면 됩니다.';
    }

    final from = q.displayHour;
    if (q.minute == 0) {
      return '짧은바늘이 가리키는 쪽이 몇 시인지 보세요. '
          '$from${_eul(from)} 정확히 가리키고 있습니다.';
    }

    final to = from == 12 ? 1 : from + 1;
    return '짧은바늘이 가리키는 쪽이 몇 시인지 보세요. '
        '$from${_gwa(from)} $to 사이에 있습니다.';
  }

  return _minuteHint(q.minute);
}

/// 분 힌트. 5분 눈금에 정확히 떨어지는지에 따라 갈린다.
///
/// 두 경우 모두 **문자판의 숫자 하나가 5분**이라는 것을 함께 말한다.
/// "3을 가리킨다"만 알려주면 3분으로 읽는다 — 시계를 오래 안 본 사람이
/// 가장 먼저 틀리는 지점이고, 그 변환이 이 과제의 실제 내용이다.
///
/// 어려움은 1분 단위라 긴바늘이 숫자 사이에 선다. 그때는 "N을 가리킨다"가
/// 틀린 말이 되므로 어느 두 숫자 사이인지를 말하고, 그 사이를 세려면
/// 필요한 작은 눈금까지 알려준다.
String _minuteHint(int minute) {
  if (minute % 5 == 0) {
    final tick = minute == 0 ? 12 : minute ~/ 5;
    return '긴바늘이 가리키는 쪽이 몇 분인지 보세요. '
        '$tick${_eul(tick)} 가리키고 있고, 숫자 하나가 5분입니다.';
  }

  final step = minute ~/ 5;
  final from = step == 0 ? 12 : step;
  final to = step + 1;
  return '긴바늘이 가리키는 쪽이 몇 분인지 보세요. '
      '$from${_gwa(from)} $to 사이에 있습니다. '
      '숫자 하나가 5분, 작은 눈금 하나가 1분입니다.';
}

/// 1..12를 한국어로 읽었을 때 받침이 있는 수.
///
/// 일·삼·육·칠·팔·십·십일. 조사를 틀리면 어르신이 읽다가 걸린다 —
/// 문장이 한 번 걸리면 힌트를 다시 읽게 되고, 그게 도움말의 목적을 해친다.
const _hasFinalConsonant = {1, 3, 6, 7, 8, 10, 11};

String _eul(int n) => _hasFinalConsonant.contains(n) ? '을' : '를';

String _gwa(int n) => _hasFinalConsonant.contains(n) ? '과' : '와';
