# 06 — Tests

Two test files: `test/wordle_state_test.dart` (engine) and
`test/wordle_widget_test.dart` (page).

## Engine tests (state)

> Target: ≥90% line coverage on `lib/src/wordle_state.dart`.

1. evaluate('AUDIO', 'ABOUT') = [correct, correct, present, correct, absent]
2. evaluate with duplicates: guess 'ALLLL', target 'APPLE' → [correct, absent, absent, absent, absent]
3. evaluate('ABBEY', 'KEBAB') = [present, present, correct, absent, present] (no double-count)
4. isValid('HELLO') is true; isValid('XXXXX') is false (not in word list)
5. submit() rejects words not in word list
6. submit() in hard mode rejects guesses that don't use all correct/present hints
7. Win after 6 correct guess sets status = won
8. Loss after 6 incorrect guesses sets status = lost and exposes the target
9. pickAnswerForDate(date) is deterministic for the same date
10. Key states are updated after each submit (key gets max(previous, new) per evaluation)
11. Widget test: 5×6 grid renders 30 tiles

## Widget tests (page)

A minimal smoke test that the page renders and the primary
interaction works:

```dart
// test/wordle_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordle/wordle.dart';

void main() {
  testWidgets('Wordle page renders', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WordlePage()));
    expect(find.byType(WordlePage), findsOneWidget);
  });
}
```

## Coverage bar

```bash
cd game_hub_modules/wordle
flutter test --coverage
# open coverage/lcov-report.html
```

Required: lines covered on `lib/src/wordle_state.dart` ≥ 90%.
The CI step in the wrapper fails the build otherwise.

## What NOT to test

- Pure widget rendering details (e.g. "the title is centered").
- SFX firing (you'd have to mock `audioplayers`; not worth it).
- The `GameModule` descriptor — it's a static const.

## How to run a single test

```bash
flutter test test/wordle_state_test.dart --plain-name "tap places"
```
