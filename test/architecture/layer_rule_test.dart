@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 레이어 규칙. kanban-board의 `dependency_rule_test.dart`에서 이 앱에
/// 해당하는 것들만 가져왔다.
///
/// 규칙마다 **비공허성 가드**를 둔다 — 검사 대상이 0개면 테스트는 아무것도
/// 보지 않으면서 초록이 된다. kanban-board가 레이어 이름을 바꾼 뒤 규칙
/// 여섯 개가 공허하게 초록이던 적이 있다.
void main() {
  final libFiles = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  List<File> under(String prefix) =>
      libFiles.where((f) => f.path.startsWith(prefix)).toList();

  test('lib/이 비어 있지 않다 (비공허성 가드)', () {
    expect(libFiles.length, greaterThan(15));
  });

  test('lib/ 최상위가 알려진 레이어 집합을 벗어나지 않는다', () {
    const known = {'config', 'data', 'domain', 'routing', 'ui'};

    final tops = Directory('lib')
        .listSync()
        .whereType<Directory>()
        .map((d) => d.path.split(Platform.pathSeparator).last)
        .toSet();

    expect(tops, isNotEmpty);
    expect(
      tops.difference(known),
      isEmpty,
      reason: '새 최상위 레이어를 만들었다면 이 집합에 의도를 적고 추가한다',
    );
  });

  test('domain/은 Flutter에 의존하지 않는다', () {
    final files = under('lib/domain/');
    expect(files.length, greaterThan(5)); // 비공허성 가드

    // `material_ui`가 목록에 있는 이유: Flutter 3.47에서 Material이
    // `package:flutter/material.dart`에서 `package:material_ui/`로 빠져나갔다.
    // 그 이름만 보고 있으면 이 규칙에 구멍이 난다 — 위젯을 들여와도
    // `package:flutter/`가 안 보이니 조용히 통과한다.
    const forbidden = ['package:flutter/', 'package:material_ui/', 'dart:ui'];

    final violations = <String>[];
    for (final file in files) {
      for (final line in file.readAsLinesSync()) {
        for (final token in forbidden) {
          if (line.contains(token)) {
            violations.add('${file.path}: ${line.trim()}');
          }
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'domain/은 순수 Dart여야 한다 — 그래야 위젯 없이 테스트된다',
    );
  });

  test('domain/은 바깥 레이어를 모른다', () {
    final files = under('lib/domain/');
    expect(files.length, greaterThan(5));

    final violations = <String>[];
    for (final file in files) {
      for (final line in file.readAsLinesSync()) {
        if (!line.startsWith('import ')) continue;
        if (line.contains('/ui/') ||
            line.contains('/routing/') ||
            line.contains('/config/')) {
          violations.add('${file.path}: ${line.trim()}');
        }
      }
    }

    expect(violations, isEmpty);
  });

  test('ui/는 config/를 모른다 (배선은 main이 한다)', () {
    final files = under('lib/ui/');
    expect(files.length, greaterThan(5));

    final violations = <String>[];
    for (final file in files) {
      for (final line in file.readAsLinesSync()) {
        if (line.startsWith('import ') && line.contains('/config/')) {
          violations.add('${file.path}: ${line.trim()}');
        }
      }
    }

    expect(violations, isEmpty);
  });

  test('생성기 구현체 이름을 아는 파일은 팩토리와 자기 자신뿐이다', () {
    const implNames = [
      'SettingsRepositoryLocal',
      'ClockQuestionGenerator',
      'ArithmeticQuestionGenerator',
      'MemoryQuestionGenerator',
      'ColorQuestionGenerator',
    ];
    final allowed = {
      'lib/config/dependencies.dart',
      'lib/data/repositories/settings/settings_repository_local.dart',
      'lib/domain/generators/question_generator_factory.dart',
      'lib/domain/generators/clock_question_generator.dart',
      'lib/domain/generators/arithmetic_question_generator.dart',
      'lib/domain/generators/memory_question_generator.dart',
      'lib/domain/generators/color_question_generator.dart',
    };

    // 비공허성 가드 — 허용 목록의 파일이 실제로 존재하는가.
    for (final path in allowed) {
      expect(File(path).existsSync(), isTrue, reason: '$path 가 없다');
    }

    final violations = <String>[];
    for (final file in libFiles) {
      if (allowed.contains(file.path)) continue;

      final text = file.readAsStringSync();
      for (final name in implNames) {
        if (text.contains(name)) violations.add('${file.path}: $name');
      }
    }

    expect(
      violations,
      isEmpty,
      reason: '어느 생성기를 쓸지 고르는 자리는 팩토리 하나여야 한다',
    );
  });
}
