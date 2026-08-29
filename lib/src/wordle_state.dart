import 'dart:math';

import 'word_data.dart';

/// Letter evaluation feedback states.
enum LetterState { correct, present, absent }

/// Game status states for Wordle.
enum WordleStatus { playing, won, lost }

/// A single submitted guess with its evaluated feedback.
class Guess {
  final String word;
  final List<LetterState> feedback;

  const Guess({required this.word, required this.feedback});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Guess &&
          word == other.word &&
          _listEquals(feedback, other.feedback);

  @override
  int get hashCode => Object.hash(word, Object.hashAll(feedback));

  @override
  String toString() => 'Guess(word: $word, feedback: $feedback)';
}

/// Evaluator providing strict letter frequency matching and hard-mode validation.
class Evaluator {
  const Evaluator._();

  /// Evaluates [guess] against [target] using standard Wordle frequency matching.
  ///
  /// - Exact matches (green / correct) are calculated first.
  /// - Unmatched instances are marked present (yellow) only up to the available
  ///   letter count in the target.
  /// - All other letters are marked absent (grey).
  static List<LetterState> evaluate(String guess, String target) {
    assert(guess.length == 5, 'Guess must be 5 letters');
    assert(target.length == 5, 'Target must be 5 letters');

    final g = guess.toUpperCase();
    final t = target.toUpperCase();

    final feedback = List<LetterState?>.filled(5, null);
    final remainingTargetCounts = <String, int>{};

    // Pass 1: exact matches (correct)
    for (var i = 0; i < 5; i++) {
      if (g[i] == t[i]) {
        feedback[i] = LetterState.correct;
      } else {
        final char = t[i];
        remainingTargetCounts[char] = (remainingTargetCounts[char] ?? 0) + 1;
      }
    }

    // Pass 2: present or absent
    for (var i = 0; i < 5; i++) {
      if (feedback[i] != null) continue;

      final char = g[i];
      final count = remainingTargetCounts[char] ?? 0;
      if (count > 0) {
        feedback[i] = LetterState.present;
        remainingTargetCounts[char] = count - 1;
      } else {
        feedback[i] = LetterState.absent;
      }
    }

    return feedback.cast<LetterState>();
  }

  /// Validates whether [guess] conforms to hard-mode rules given [previousGuesses].
  ///
  /// - Every confirmed correct letter must remain in the same position.
  /// - Every confirmed present letter must be included somewhere in the guess.
  static bool validateHardMode(String guess, List<Guess> previousGuesses) {
    final g = guess.toUpperCase();

    for (final prev in previousGuesses) {
      final prevWord = prev.word.toUpperCase();
      for (var i = 0; i < 5; i++) {
        if (prev.feedback[i] == LetterState.correct) {
          if (g[i] != prevWord[i]) {
            return false;
          }
        }
      }

      for (var i = 0; i < 5; i++) {
        if (prev.feedback[i] == LetterState.present) {
          final requiredChar = prevWord[i];
          if (!g.contains(requiredChar)) {
            return false;
          }
        }
      }
    }

    return true;
  }
}

/// Word vocabulary provider containing valid guess words and curated answers.
class WordList {
  final Set<String> validWords;
  final List<String> answers;

  const WordList({
    required this.validWords,
    required this.answers,
  });

  /// Factory creating standard embedded Wordle dictionary.
  factory WordList.embedded() {
    return const WordList(
      validWords: kValidWords,
      answers: kCuratedAnswers,
    );
  }

  /// Returns true if [word] is a valid 5-letter dictionary entry.
  bool isValid(String word) {
    if (word.length != 5) return false;
    final upper = word.toUpperCase();
    return validWords.contains(upper) || answers.contains(upper);
  }

  /// Deterministically picks an answer word for a given calendar [date].
  String pickAnswerForDate(DateTime date) {
    if (answers.isEmpty) return 'APPLE';
    final epoch = DateTime.utc(2022, 1, 1);
    final days = date.toUtc().difference(epoch).inDays;
    final index = ((days % answers.length) + answers.length) % answers.length;
    return answers[index];
  }

  /// Picks a random curated answer using [random].
  String pickRandomAnswer(Random random) {
    if (answers.isEmpty) return 'APPLE';
    return answers[random.nextInt(answers.length)];
  }
}

/// Pure Dart state engine for Wordle.
class WordleState {
  static const int wordLength = 5;
  static const int defaultMaxAttempts = 6;

  final String target;
  final List<Guess> guesses;
  final String currentInput;
  final WordleStatus status;
  final bool hardMode;
  final Map<String, LetterState> keyStates;
  final int maxAttempts;
  final String? errorMessage;
  final bool lastGuessValid;
  final bool lastGuessWon;
  final bool lastGuessLost;

  const WordleState({
    required this.target,
    required this.guesses,
    required this.currentInput,
    required this.status,
    required this.hardMode,
    required this.keyStates,
    this.maxAttempts = defaultMaxAttempts,
    this.errorMessage,
    this.lastGuessValid = false,
    this.lastGuessWon = false,
    this.lastGuessLost = false,
  });

  /// Factory creating an initial Wordle game state.
  factory WordleState.initial({
    String? target,
    bool hardMode = false,
    WordList? wordList,
    int? seed,
    DateTime? date,
    int maxAttempts = defaultMaxAttempts,
  }) {
    final list = wordList ?? WordList.embedded();
    final String chosenTarget;
    if (target != null) {
      chosenTarget = target.toUpperCase();
    } else if (date != null) {
      chosenTarget = list.pickAnswerForDate(date);
    } else {
      final rng = seed != null ? Random(seed) : Random();
      chosenTarget = list.pickRandomAnswer(rng);
    }

    return WordleState(
      target: chosenTarget,
      guesses: const [],
      currentInput: '',
      status: WordleStatus.playing,
      hardMode: hardMode,
      keyStates: const {},
      maxAttempts: maxAttempts,
      errorMessage: null,
      lastGuessValid: false,
      lastGuessWon: false,
      lastGuessLost: false,
    );
  }

  /// Appends a letter to the current input row.
  WordleState enterLetter(String letter) {
    if (status != WordleStatus.playing) return this;
    if (currentInput.length >= wordLength) return this;

    final sanitized = letter.trim().toUpperCase();
    if (sanitized.length != 1 ||
        sanitized.codeUnitAt(0) < 65 ||
        sanitized.codeUnitAt(0) > 90) {
      return this;
    }

    return copyWith(
      currentInput: currentInput + sanitized,
      errorMessage: null,
      lastGuessValid: false,
      lastGuessWon: false,
      lastGuessLost: false,
    );
  }

  /// Deletes the most recent letter from current input.
  WordleState backspace() {
    if (status != WordleStatus.playing) return this;
    if (currentInput.isEmpty) return this;

    return copyWith(
      currentInput: currentInput.substring(0, currentInput.length - 1),
      errorMessage: null,
      lastGuessValid: false,
      lastGuessWon: false,
      lastGuessLost: false,
    );
  }

  /// Submits the current 5-letter word for evaluation.
  WordleState submit(WordList wordList) {
    if (status != WordleStatus.playing) return this;

    if (currentInput.length < wordLength) {
      return copyWith(
        errorMessage: 'Not enough letters',
        lastGuessValid: false,
      );
    }

    if (!wordList.isValid(currentInput)) {
      return copyWith(
        errorMessage: 'Not in word list',
        lastGuessValid: false,
      );
    }

    if (hardMode && !Evaluator.validateHardMode(currentInput, guesses)) {
      return copyWith(
        errorMessage: 'Must use all revealed hints in hard mode',
        lastGuessValid: false,
      );
    }

    final feedback = Evaluator.evaluate(currentInput, target);
    final updatedGuesses = List<Guess>.from(guesses)
      ..add(Guess(word: currentInput, feedback: feedback));

    // Update keyboard key states with priority: correct (2) > present (1) > absent (0)
    final updatedKeyStates = Map<String, LetterState>.from(keyStates);
    for (var i = 0; i < wordLength; i++) {
      final char = currentInput[i];
      final currentScore = _keyPriority(updatedKeyStates[char]);
      final newScore = _keyPriority(feedback[i]);
      if (newScore > currentScore) {
        updatedKeyStates[char] = feedback[i];
      }
    }

    var newStatus = WordleStatus.playing;
    var didWin = false;
    var didLose = false;

    if (currentInput.toUpperCase() == target.toUpperCase()) {
      newStatus = WordleStatus.won;
      didWin = true;
    } else if (updatedGuesses.length >= maxAttempts) {
      newStatus = WordleStatus.lost;
      didLose = true;
    }

    return WordleState(
      target: target,
      guesses: updatedGuesses,
      currentInput: '',
      status: newStatus,
      hardMode: hardMode,
      keyStates: updatedKeyStates,
      maxAttempts: maxAttempts,
      errorMessage: null,
      lastGuessValid: true,
      lastGuessWon: didWin,
      lastGuessLost: didLose,
    );
  }

  /// Toggles hard mode (allowed only before first guess).
  WordleState toggleHardMode() {
    if (guesses.isNotEmpty) {
      return copyWith(
        errorMessage: 'Hard mode can only be changed at start of game',
      );
    }
    return copyWith(hardMode: !hardMode, errorMessage: null);
  }

  /// Starts a new game session.
  WordleState newGame({
    String? targetWord,
    int? seed,
    DateTime? date,
    bool? hardMode,
    WordList? wordList,
  }) {
    return WordleState.initial(
      target: targetWord,
      hardMode: hardMode ?? this.hardMode,
      wordList: wordList,
      seed: seed,
      date: date,
      maxAttempts: maxAttempts,
    );
  }

  /// Copies this state with specified values updated.
  WordleState copyWith({
    String? target,
    List<Guess>? guesses,
    String? currentInput,
    WordleStatus? status,
    bool? hardMode,
    Map<String, LetterState>? keyStates,
    int? maxAttempts,
    String? errorMessage,
    bool? lastGuessValid,
    bool? lastGuessWon,
    bool? lastGuessLost,
  }) {
    return WordleState(
      target: target ?? this.target,
      guesses: guesses ?? List<Guess>.from(this.guesses),
      currentInput: currentInput ?? this.currentInput,
      status: status ?? this.status,
      hardMode: hardMode ?? this.hardMode,
      keyStates: keyStates ?? Map<String, LetterState>.from(this.keyStates),
      maxAttempts: maxAttempts ?? this.maxAttempts,
      errorMessage: errorMessage,
      lastGuessValid: lastGuessValid ?? this.lastGuessValid,
      lastGuessWon: lastGuessWon ?? this.lastGuessWon,
      lastGuessLost: lastGuessLost ?? this.lastGuessLost,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WordleState &&
          target == other.target &&
          currentInput == other.currentInput &&
          status == other.status &&
          hardMode == other.hardMode &&
          maxAttempts == other.maxAttempts &&
          _listEquals(guesses, other.guesses);

  @override
  int get hashCode => Object.hash(
        target,
        currentInput,
        status,
        hardMode,
        maxAttempts,
        Object.hashAll(guesses),
      );

  @override
  String toString() =>
      'WordleState(target: $target, guesses: ${guesses.length}/$maxAttempts, status: $status, input: "$currentInput")';
}

int _keyPriority(LetterState? state) {
  if (state == null) return -1;
  switch (state) {
    case LetterState.correct:
      return 3;
    case LetterState.present:
      return 2;
    case LetterState.absent:
      return 1;
  }
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
