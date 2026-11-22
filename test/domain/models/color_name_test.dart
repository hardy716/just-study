import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/models/color_name.dart';

void main() {
  test('색이 열 가지다', () {
    expect(ColorName.values, hasLength(10));
  });

  test('한글 이름이 서로 다르다 — 낱말로 화면에 뜬다', () {
    expect(ColorName.values.map((c) => c.label).toSet(), hasLength(10));
  });

  test('이웃은 서로를 가리킨다', () {
    // 짝이 어긋나면 어려움에서 "정답의 이웃"과 "이웃의 정답"이 달라진다.
    for (final c in ColorName.values) {
      expect(c.neighbor.neighbor, c, reason: '${c.label}의 짝이 어긋난다');
    }
  });

  test('자기 자신이 이웃인 색은 없다', () {
    for (final c in ColorName.values) {
      expect(c.neighbor, isNot(c), reason: c.label);
    }
  });

  test('이웃 관계가 다섯 쌍으로 갈라진다', () {
    // 열 색이 두 개씩 짝을 이뤄야 한다. 셋이 물리면 어려움의 오답
    // 구성이 난이도마다 달라진다.
    final pairs = {
      for (final c in ColorName.values)
        {c.name, c.neighbor.name}.toList()..sort()
    }.map((p) => p.join('-')).toSet();

    expect(pairs, hasLength(5));
  });
}
