import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordle/src/wordle_state.dart';

void main() {
  group('Wordle Evaluator & Logic Tests', () {
    test('evaluate exact and partial matches correctly', () {
      final feedback = Evaluator.evaluate('AUDIO', 'ABOUT');
      expect(feedback, equals([
        LetterState.correct, // A == A
        LetterState.present, // U in ABOUT
        LetterState.absent,  // D not in ABOUT
        LetterState.absent,  // I not in ABOUT
        LetterState.present, // O in ABOUT
      ]));
    });

    test('evaluate handles duplicate letters without over-counting', () {
      // Target: APPLE (one A, two P, one L, one E)
      // Guess: ALLLL (one A, four L)
      // Pos 0: A == A -> correct
      // Pos 3: L == L -> correct (exhausts the 1 'L' in target)
      // Pos 1, 2, 4: L -> absent (no remaining 'L' available)
      final feedback1 = Evaluator.evaluate('ALLLL', 'APPLE');
      expect(feedback1, equals([
        LetterState.correct,
        LetterState.absent,
        LetterState.absent,
        LetterState.correct,
        LetterState.absent,
      ]));

      // Target: KEBAB (one K, one E, two B, one A)
      // Guess:  ABBEY (one A, two B, one E, one Y)
      // Exact match pass: pos 2 (B == B) -> correct (remaining B: 1)
      // Second pass:
      // pos 0: A in target -> present (remaining A: 0)
      // pos 1: B in target -> present (remaining B: 0)
      // pos 3: E in target -> present (remaining E: 0)
      // pos 4: Y not in target -> absent
      final feedback2 = Evaluator.evaluate('ABBEY', 'KEBAB');
      expect(feedback2, equals([
        LetterState.present,
        LetterState.present,
        LetterState.correct,
        LetterState.present,
        LetterState.absent,
      ]));

      // Adversarial test: Guess SPEED with Target ERASE (two E's in ERASE)
      // S in ERASE -> present (pos 0)
      // P not in ERASE -> absent (pos 1)
      // E in ERASE -> present (pos 2)
      // E in ERASE -> present (pos 3)
      // D not in ERASE -> absent (pos 4)
      final feedbackSpeedErase = Evaluator.evaluate('SPEED', 'ERASE');
      expect(feedbackSpeedErase, equals([
        LetterState.present,
        LetterState.absent,
        LetterState.present,
        LetterState.present,
        LetterState.absent,
      ]));

      // Adversarial test: Guess SPEED with Target ABIDE (one E in ABIDE at pos 4)
      // S not in ABIDE -> absent
      // P not in ABIDE -> absent
      // E in ABIDE -> present (pos 2)
      // E in ABIDE -> absent (pos 3, only 1 E in ABIDE, already claimed)
      // D in ABIDE -> present (pos 4)
      final feedbackSpeedAbide = Evaluator.evaluate('SPEED', 'ABIDE');
      expect(feedbackSpeedAbide, equals([
        LetterState.absent,
        LetterState.absent,
        LetterState.present,
        LetterState.absent,
        LetterState.present,
      ]));

      // Adversarial test: Guess GEESE with Target EERIE (three E's in EERIE at 0, 1, 4)
      // Pos 1 (E == E) -> correct
      // Pos 4 (E == E) -> correct
      // Pos 2 (E in EERIE) -> present (claims 3rd E from pos 0 of target)
      // Pos 0 (G not in EERIE) -> absent
      // Pos 3 (S not in EERIE) -> absent
      final feedbackGeeseEerie = Evaluator.evaluate('GEESE', 'EERIE');
      expect(feedbackGeeseEerie, equals([
        LetterState.absent,
        LetterState.correct,
        LetterState.present,
        LetterState.absent,
        LetterState.correct,
      ]));
    });

    test('Hard mode validator enforces correct and present letter rules', () {
      final previousGuesses = [
        const Guess(
          word: 'CRANE',
          feedback: [
            LetterState.absent,  // C
            LetterState.present, // R
            LetterState.correct, // A
            LetterState.absent,  // N
            LetterState.absent,  // E
          ],
        ),
      ];

      // Guess must have 'A' at index 2, and must contain 'R'
      expect(Evaluator.validateHardMode('TRAIN', previousGuesses), isTrue);

      // Missing 'A' at index 2 -> rejected
      expect(Evaluator.validateHardMode('ROBOT', previousGuesses), isFalse);

      // Missing 'R' -> rejected
      expect(Evaluator.validateHardMode('SLATE', previousGuesses), isFalse);
    });
  });

  group('WordList Dictionary Tests', () {
    test('isValid validates 5-letter vocabulary correctly', () {
      final wordList = WordList.embedded();
      expect(wordList.isValid('HELLO'), isTrue);
      expect(wordList.isValid('APPLE'), isTrue);
      expect(wordList.isValid('XXXXX'), isFalse);
      expect(wordList.isValid('HI'), isFalse);
      expect(wordList.isValid('TOOLONG'), isFalse);
    });

    test('pickAnswerForDate is deterministic for the same date', () {
      final wordList = WordList.embedded();
      final date1 = DateTime(2026, 4, 17);
      final date2 = DateTime(2026, 4, 17);
      final date3 = DateTime(2026, 4, 18);

      final word1 = wordList.pickAnswerForDate(date1);
      final word2 = wordList.pickAnswerForDate(date2);
      final word3 = wordList.pickAnswerForDate(date3);

      expect(word1, equals(word2));
      expect(wordList.isValid(word1), isTrue);
      expect(wordList.isValid(word3), isTrue);
    });

    test('pickRandomAnswer returns valid answer from RNG seed', () {
      final wordList = WordList.embedded();
      final word = wordList.pickRandomAnswer(Random(123));
      expect(word.length, equals(5));
      expect(wordList.isValid(word), isTrue);
    });
  });

  group('WordleState Gameplay Transitions', () {
    test('Initial state setup', () {
      final state = WordleState.initial(
        target: 'REACT',
        hardMode: true,
      );

      expect(state.target, equals('REACT'));
      expect(state.hardMode, isTrue);
      expect(state.status, equals(WordleStatus.playing));
      expect(state.currentInput, isEmpty);
      expect(state.guesses, isEmpty);
      expect(state.keyStates, isEmpty);
      expect(state.maxAttempts, equals(6));
    });

    test('enterLetter and backspace manipulations', () {
      var state = WordleState.initial(target: 'REACT');

      state = state.enterLetter('h');
      state = state.enterLetter('E');
      state = state.enterLetter('l');
      state = state.enterLetter('l');
      state = state.enterLetter('o');
      expect(state.currentInput, equals('HELLO'));

      // Overflow letters ignored
      state = state.enterLetter('x');
      expect(state.currentInput, equals('HELLO'));

      // Non-alphabet ignored
      state = state.enterLetter('1');
      expect(state.currentInput, equals('HELLO'));

      // Backspace removes letter
      state = state.backspace();
      expect(state.currentInput, equals('HELL'));

      state = state.backspace();
      state = state.backspace();
      state = state.backspace();
      state = state.backspace();
      expect(state.currentInput, isEmpty);

      // Backspace on empty is no-op
      state = state.backspace();
      expect(state.currentInput, isEmpty);
    });

    test('submit rejects short words and invalid dictionary entries', () {
      final wordList = WordList.embedded();
      var state = WordleState.initial(target: 'REACT');

      // Short input
      state = state.enterLetter('H').enterLetter('I');
      state = state.submit(wordList);
      expect(state.errorMessage, equals('Not enough letters'));
      expect(state.guesses, isEmpty);

      // Clear and enter invalid word
      state = state.backspace().backspace();
      state = state.enterLetter('X').enterLetter('X').enterLetter('X').enterLetter('X').enterLetter('X');
      state = state.submit(wordList);
      expect(state.errorMessage, equals('Not in word list'));
      expect(state.guesses, isEmpty);
    });

    test('Hard mode rejects invalid subsequent guess', () {
      final wordList = WordList.embedded();
      var state = WordleState.initial(target: 'REACT', hardMode: true);

      // First guess: CRANE (C: present, R: present, A: correct, N: absent, E: present)
      state = state.enterLetter('C').enterLetter('R').enterLetter('A').enterLetter('N').enterLetter('E');
      state = state.submit(wordList);
      expect(state.guesses.length, equals(1));

      // Second guess missing A at index 2 or missing C/R/E
      state = state.enterLetter('S').enterLetter('L').enterLetter('O').enterLetter('P').enterLetter('E');
      state = state.submit(wordList);
      expect(state.errorMessage, contains('hard mode'));
      expect(state.guesses.length, equals(1));
    });

    test('Winning guess triggers WordleStatus.won', () {
      final wordList = WordList.embedded();
      var state = WordleState.initial(target: 'PLANT');

      state = state.enterLetter('P').enterLetter('L').enterLetter('A').enterLetter('N').enterLetter('T');
      state = state.submit(wordList);

      expect(state.status, equals(WordleStatus.won));
      expect(state.lastGuessWon, isTrue);
      expect(state.guesses.length, equals(1));
      expect(state.guesses.first.feedback, equals(List.filled(5, LetterState.correct)));

      // Further inputs ignored once won
      final afterWin = state.enterLetter('A');
      expect(afterWin, equals(state));
    });

    test('6 failed guesses triggers WordleStatus.lost and exposes target', () {
      final wordList = WordList.embedded();
      var state = WordleState.initial(target: 'PLANT');

      for (var i = 0; i < 6; i++) {
        state = state.enterLetter('H').enterLetter('E').enterLetter('L').enterLetter('L').enterLetter('O');
        state = state.submit(wordList);
      }

      expect(state.guesses.length, equals(6));
      expect(state.status, equals(WordleStatus.lost));
      expect(state.lastGuessLost, isTrue);
      expect(state.target, equals('PLANT'));
    });

    test('Keyboard key states maintain highest precedence (correct > present > absent)', () {
      final wordList = WordList.embedded();
      // Target: SPEED
      // Guess 1: ERASE -> E is at pos 0 (present) and pos 4 (absent)
      // Guess 2: SHINE -> S is at pos 0 (correct), E is at pos 4 (absent)
      var state = WordleState.initial(target: 'SPEED');

      state = state.enterLetter('E').enterLetter('R').enterLetter('A').enterLetter('S').enterLetter('E');
      state = state.submit(wordList);
      expect(state.keyStates['E'], equals(LetterState.present));

      state = state.enterLetter('S').enterLetter('H').enterLetter('I').enterLetter('N').enterLetter('E');
      state = state.submit(wordList);
      expect(state.keyStates['S'], equals(LetterState.correct));
      // E should remain present or correct, never downgraded to absent
      expect(state.keyStates['E'], equals(LetterState.present));
    });

    test('toggleHardMode only allowed before first guess', () {
      final wordList = WordList.embedded();
      var state = WordleState.initial(target: 'REACT');
      expect(state.hardMode, isFalse);

      state = state.toggleHardMode();
      expect(state.hardMode, isTrue);

      state = state.toggleHardMode();
      expect(state.hardMode, isFalse);

      // Make a guess
      state = state.enterLetter('H').enterLetter('E').enterLetter('L').enterLetter('L').enterLetter('O');
      state = state.submit(wordList);

      // Attempting to toggle after guess is rejected
      state = state.toggleHardMode();
      expect(state.errorMessage, contains('Hard mode can only be changed'));
      expect(state.hardMode, isFalse);
    });

    test('newGame resets game state properly', () {
      final wordList = WordList.embedded();
      var state = WordleState.initial(target: 'REACT');
      state = state.enterLetter('H').enterLetter('E').enterLetter('L').enterLetter('L').enterLetter('O');
      state = state.submit(wordList);

      final fresh = state.newGame(targetWord: 'APPLE', wordList: wordList);
      expect(fresh.target, equals('APPLE'));
      expect(fresh.guesses, isEmpty);
      expect(fresh.status, equals(WordleStatus.playing));
    });

    test('Guess and WordleState equality, hashCode, and toString', () {
      const g1 = Guess(word: 'HELLO', feedback: [LetterState.correct]);
      const g2 = Guess(word: 'HELLO', feedback: [LetterState.correct]);
      const g3 = Guess(word: 'WORLD', feedback: [LetterState.absent]);

      expect(g1, equals(g2));
      expect(g1.hashCode, equals(g2.hashCode));
      expect(g1 == g3, isFalse);
      expect(g1.toString(), contains('HELLO'));

      final s1 = WordleState.initial(target: 'HELLO');
      final s2 = s1.copyWith(currentInput: 'H');
      expect(s1 == s2, isFalse);
      expect(s1.toString(), contains('HELLO'));
    });
  });
}
