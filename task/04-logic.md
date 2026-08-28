# 04 — Logic

> The engine lives in `lib/src/wordle_state.dart`. **No imports of
> `package:flutter/*` allowed in this file.** The page imports the
> state, not the other way around.

## Class diagram

```
wordle_state.dart (pure Dart)
  └── classes listed below
wordle_page.dart (Flutter)
  └── owns the State subclass that wraps wordle_state
```

## Classes

### `LetterState`

enum { correct, present, absent }

### `WordleStatus`

enum { playing, won, lost }

### `Guess`

String word, List<LetterState> feedback

### `WordleState`

String target, List<Guess> guesses, WordleStatus status, bool hardMode, Map<String, LetterState> keyStates. Methods: enterLetter(String), backspace(), submit(), newGame({int? seed}).

### `WordList`

Loads word_list.json + answers.json from assets; isValid(word), pickAnswerForDate(DateTime).

### `Evaluator`

evaluate(guess, target) -> List<LetterState>. Handles duplicate letters correctly: each target letter can be marked correct or present at most once.

## Hard rules

1. **No `Widget` or `BuildContext` references** in the state file.
   If a UI helper is needed, put it in `*_page.dart`.
2. **No `import 'package:flutter/...'`** in the state file.
   Use only `dart:core`, `dart:math`, `dart:collection`.
3. **Constructor takes everything it needs** — no global state.
   The page passes initial values and listens via `Stream` or
   `Listenable` if needed.
4. **Methods return new state, not mutate** when possible. For
   performance-critical loops (e.g. 2048 slide), in-place mutation
   is OK as long as the previous state is captured for undo.
5. **Seedable RNG** for any shuffle/random. Use `Random(seed)` so
   tests can be deterministic.

## Integration with the page

```dart
class WordlePage extends StatefulWidget {{
  const WordlePage({{super.key}});
  @override
  State<WordlePage> createState() => _WordlePageState();
}}

class _WordlePageState extends State<WordlePage> {{
  late WordleState _state;

  @override
  void initState() {{
    super.initState();
    _state = WordleState.initial();
  }}

  void _onAction(...) {{
    setState(() {{
      _state = _state.copyWith(...);
    }});
    SfxPlayer.instance.play('tap');
  }}

  @override
  Widget build(BuildContext context) => /* see 05-ui.md */;
}}
```
