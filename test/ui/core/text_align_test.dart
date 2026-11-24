@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 글자 정렬은 **가운데 하나**로 통일한다.
///
/// 홈에 그림을 붙이면서 그 버튼만 왼쪽이 된 적이 있다. 한 화면 안에서
/// 기준선이 둘이면 눈이 어디를 따라가야 할지 모르고, 그 어긋남이
/// '대충 만들었다'로 읽힌다.
///
/// 규칙을 깨야 할 이유가 생기면 이 테스트를 고치면서 **왜인지 적는다**.
/// 조용히 어긋나는 것만 막는다.
void main() {
  final files = Directory('lib/ui')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  test('lib/ui/ 가 비어 있지 않다 (비공허성 가드)', () {
    expect(files.length, greaterThan(10));
  });

  test('textAlign 은 center 만 쓴다', () {
    final offenders = <String>[];

    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (!line.contains('textAlign:')) continue;
        if (line.contains('TextAlign.center')) continue;
        offenders.add('${file.path}:${i + 1}: ${line.trim()}');
      }
    }

    expect(
      offenders,
      isEmpty,
      reason: '정렬이 섞이면 기준선이 둘이 된다. 바꿀 이유가 있으면 '
          '이 테스트부터 고치고 까닭을 적어라',
    );
  });

  test('실제로 가운데 정렬을 쓰고 있다 (비공허성 가드)', () {
    // 위 테스트는 `textAlign:`이 하나도 없어도 통과한다. 쓰고 있는지를
    // 따로 확인해야 규칙이 공허해지지 않는다.
    final count = files
        .expand((f) => f.readAsLinesSync())
        .where((l) => l.contains('TextAlign.center'))
        .length;

    expect(count, greaterThan(8), reason: '가운데 정렬이 $count곳뿐이다');
  });
}
