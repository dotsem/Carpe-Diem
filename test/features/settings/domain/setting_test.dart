import 'package:carpe_diem/features/settings/domain/setting.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('boolean reads, falls back and encodes', () {
    final s = Setting.boolean('k', true);
    expect(s.read({'k': 'false'}), isFalse);
    expect(s.read({}), isTrue);
    expect(s.encode(false), 'false');
  });

  test('integer reads, falls back on garbage and encodes', () {
    final s = Setting.integer('k', 7);
    expect(s.read({'k': '12'}), 12);
    expect(s.read({'k': 'x'}), 7);
    expect(s.encode(3), '3');
  });

  test('decimal reads, falls back and encodes', () {
    final s = Setting.decimal('k', 0.5);
    expect(s.read({'k': '1.5'}), 1.5);
    expect(s.read({}), 0.5);
    expect(s.encode(2.5), '2.5');
  });

  test('text reads, falls back and encodes as-is', () {
    final s = Setting.text('k', 'weekly');
    expect(s.read({'k': 'daily'}), 'daily');
    expect(s.read({}), 'weekly');
    expect(s.encode('daily'), 'daily');
  });

  test('optionalText reads null when missing and encodes null as delete', () {
    final s = Setting.optionalText('k');
    expect(s.read({}), isNull);
    expect(s.read({'k': 'p1'}), 'p1');
    expect(s.encode('p1'), 'p1');
    expect(s.encode(null), isNull);
  });

  test('enumerated reads by name, falls back on unknown, encodes name', () {
    final s = Setting.enumerated('k', ThemeMode.values, ThemeMode.system);
    expect(s.read({'k': 'dark'}), ThemeMode.dark);
    expect(s.read({'k': 'nope'}), ThemeMode.system);
    expect(s.read({}), ThemeMode.system);
    expect(s.encode(ThemeMode.light), 'light');
  });

  test('exposes key and fallback', () {
    final s = Setting.integer('max', 7);
    expect(s.key, 'max');
    expect(s.fallback, 7);
  });
}
