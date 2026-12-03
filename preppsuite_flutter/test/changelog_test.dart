import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CHANGELOG.md collects every change a user notices, from the moment it
/// is on main; a release turns its "Unveröffentlicht" section into the
/// version's own, and the release text and the App Store notes are written
/// from that section.
void main() {
  final changelog = File('../CHANGELOG.md').readAsStringSync();
  final headings = RegExp(
    r'^## (.+)$',
    multiLine: true,
  ).allMatches(changelog).map((m) => m.group(1)!.trim()).toList();

  test('there is always a section for what is not released yet, first', () {
    expect(headings, isNotEmpty);
    expect(headings.first, 'Unveröffentlicht');
  });

  test('the version in pubspec.yaml has its own section, with a date', () {
    final version = RegExp(
      r'^version: (\d+\.\d+\.\d+)\+',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1)!;
    expect(
      headings,
      contains(
        matches(RegExp('^${RegExp.escape(version)} – \\d{4}-\\d{2}-\\d{2}\$')),
      ),
      reason: 'a release renames "Unveröffentlicht" to "$version – <date>"',
    );
  });

  test('released sections run from new to old', () {
    final versions = [
      for (final heading in headings.skip(1))
        heading.split(' – ').first.split('.').map(int.parse).toList(),
    ];
    for (var i = 1; i < versions.length; i++) {
      final newer = versions[i - 1];
      final older = versions[i];
      final cmp = newer[0] != older[0]
          ? newer[0] - older[0]
          : newer[1] != older[1]
          ? newer[1] - older[1]
          : newer[2] - older[2];
      expect(
        cmp,
        greaterThan(0),
        reason: '${headings[i]} must come before ${headings[i + 1]}',
      );
    }
  });
}
