import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_assets/game_assets.dart';

import 'wordle_state.dart';

/// Flutter UI page for Wordle.
class WordlePage extends StatefulWidget {
  const WordlePage({super.key});

  @override
  State<WordlePage> createState() => _WordlePageState();
}

class _WordlePageState extends State<WordlePage> with SingleTickerProviderStateMixin {
  late WordleState _state;
  late final WordList _wordList;
  final FocusNode _focusNode = FocusNode();

  // Persistent session stats
  int _played = 0;
  int _wins = 0;
  int _currentStreak = 0;
  int _maxStreak = 0;

  @override
  void initState() {
    super.initState();
    _wordList = WordList.embedded();
    _state = WordleState.initial(wordList: _wordList);
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _onKeyPress(String key) {
    if (_state.status != WordleStatus.playing) return;

    if (key == 'ENTER') {
      _onSubmit();
    } else if (key == 'BACKSPACE' || key == 'DEL') {
      setState(() {
        _state = _state.backspace();
      });
      SfxPlayer.instance.play('tap');
    } else if (key.length == 1) {
      setState(() {
        _state = _state.enterLetter(key);
      });
      SfxPlayer.instance.play('tap');
    }
  }

  void _onSubmit() {
    final nextState = _state.submit(_wordList);

    if (nextState.errorMessage != null) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(nextState.errorMessage!),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      setState(() {
        _state = nextState;
      });
      return;
    }

    setState(() {
      _state = nextState;
    });

    if (_state.lastGuessWon) {
      _played++;
      _wins++;
      _currentStreak++;
      if (_currentStreak > _maxStreak) {
        _maxStreak = _currentStreak;
      }
      SfxPlayer.instance.play('win');
      _showEndDialog(isWin: true);
    } else if (_state.lastGuessLost) {
      _played++;
      _currentStreak = 0;
      SfxPlayer.instance.play('lose');
      _showEndDialog(isWin: false);
    } else {
      SfxPlayer.instance.play('score');
    }
  }

  void _onRestart() {
    setState(() {
      _state = _state.newGame(wordList: _wordList);
    });
    SfxPlayer.instance.play('tap');
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter) {
      _onKeyPress('ENTER');
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.backspace) {
      _onKeyPress('BACKSPACE');
      return KeyEventResult.handled;
    } else if (key.keyLabel.length == 1 &&
        RegExp(r'^[a-zA-Z]$').hasMatch(key.keyLabel)) {
      _onKeyPress(key.keyLabel.toUpperCase());
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Theme(
      data: buildGameTheme(Theme.of(context).brightness),
      child: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: Scaffold(
          backgroundColor: isDark ? const Color(0xFF0B1120) : const Color(0xFFF1F5F9),
          appBar: GameAppBar(
            title: 'Wordle',
            score: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_state.hardMode)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.shade700,
                      borderRadius: BorderRadius.circular(GameTokens.radiusSm),
                    ),
                    child: const Text(
                      'HARD',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: 'Stats',
                  icon: const Icon(Icons.bar_chart_rounded, color: Colors.white70),
                  onPressed: () => _showStatsModal(context),
                ),
              ],
            ),
            onRestart: _onRestart,
            onSettings: () => _showSettingsSheet(context),
          ),
          body: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 12),
                // 5x6 Board Grid
                Expanded(
                  child: Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 350),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      child: AspectRatio(
                        aspectRatio: 5 / 6,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(6, (rowIndex) {
                            return _buildWordleRow(rowIndex);
                          }),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // On-screen 3-row QWERTY Keyboard
                _buildKeyboard(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWordleRow(int rowIndex) {
    final isSubmitted = rowIndex < _state.guesses.length;
    final isCurrent = rowIndex == _state.guesses.length;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (colIndex) {
        String letter = '';
        LetterState? state;

        if (isSubmitted) {
          final guess = _state.guesses[rowIndex];
          letter = guess.word[colIndex];
          state = guess.feedback[colIndex];
        } else if (isCurrent && colIndex < _state.currentInput.length) {
          letter = _state.currentInput[colIndex];
        }

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.all(3.0),
            child: AspectRatio(
              aspectRatio: 1.0,
              child: _buildTile(letter, state, isCurrent),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildTile(String letter, LetterState? state, bool isCurrent) {
    Color bgColor;
    Color borderColor;
    Color textColor = Colors.white;

    if (state != null) {
      switch (state) {
        case LetterState.correct:
          bgColor = const Color(0xFF10B981); // Vibrant emerald
          borderColor = const Color(0xFF059669);
          break;
        case LetterState.present:
          bgColor = const Color(0xFFF59E0B); // Amber
          borderColor = const Color(0xFFD97706);
          break;
        case LetterState.absent:
          bgColor = const Color(0xFF334155); // Dark slate
          borderColor = const Color(0xFF1E293B);
          break;
      }
    } else if (letter.isNotEmpty) {
      bgColor = const Color(0xFF1E293B);
      borderColor = const Color(0xFF64748B);
    } else {
      bgColor = const Color(0xFF0F172A);
      borderColor = const Color(0xFF1E293B);
    }

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 2),
        boxShadow: state != null && state == LetterState.correct
            ? [
                BoxShadow(
                  color: const Color(0xFF10B981).withValues(alpha: 0.3),
                  blurRadius: 8,
                ),
              ]
            : null,
      ),
      child: Center(
        child: Text(
          letter,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: textColor,
          ),
        ),
      ),
    );
  }

  Widget _buildKeyboard() {
    const row1 = ['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'];
    const row2 = ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L'];
    const row3 = ['ENTER', 'Z', 'X', 'C', 'V', 'B', 'N', 'M', 'BACKSPACE'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      constraints: const BoxConstraints(maxWidth: 500),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildKeyboardRow(row1),
          const SizedBox(height: 6),
          _buildKeyboardRow(row2),
          const SizedBox(height: 6),
          _buildKeyboardRow(row3),
        ],
      ),
    );
  }

  Widget _buildKeyboardRow(List<String> keys) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: keys.map((key) {
        final isSpecial = key == 'ENTER' || key == 'BACKSPACE';
        final flex = isSpecial ? 3 : 2;

        final state = _state.keyStates[key];
        Color keyBgColor = const Color(0xFF1E293B);
        Color textColor = Colors.white;

        if (state != null) {
          switch (state) {
            case LetterState.correct:
              keyBgColor = const Color(0xFF10B981);
              break;
            case LetterState.present:
              keyBgColor = const Color(0xFFF59E0B);
              break;
            case LetterState.absent:
              keyBgColor = const Color(0xFF0F172A);
              textColor = Colors.white38;
              break;
          }
        }

        return Expanded(
          flex: flex,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.5),
            child: SizedBox(
              height: 48,
              child: Material(
                color: keyBgColor,
                borderRadius: BorderRadius.circular(6),
                child: InkWell(
                  onTap: () => _onKeyPress(key),
                  borderRadius: BorderRadius.circular(6),
                  child: Center(
                    child: isSpecial
                        ? (key == 'BACKSPACE'
                            ? const Icon(Icons.backspace_outlined, size: 18, color: Colors.white)
                            : const Text(
                                'ENTER',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ))
                        : Text(
                            key,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  void _showEndDialog({required bool isWin}) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final emojiGrid = _generateEmojiGrid();

        return AlertDialog(
          title: Text(isWin ? 'Splendid!' : 'Game Over'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isWin
                    ? 'You solved it in ${_state.guesses.length}/6 tries!'
                    : 'The word was: ${_state.target}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: GameTokens.md),
              Container(
                padding: const EdgeInsets.all(GameTokens.sm),
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(GameTokens.radiusSm),
                ),
                child: Text(
                  emojiGrid,
                  style: const TextStyle(fontSize: 16, height: 1.3),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: 'Wordle ${_state.guesses.length}/6\n\n$emojiGrid'));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Results copied to clipboard!')),
                );
              },
              child: const Text('Share'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _onRestart();
              },
              child: const Text('Play Again'),
            ),
          ],
        );
      },
    );
  }

  String _generateEmojiGrid() {
    final buffer = StringBuffer();
    for (final g in _state.guesses) {
      for (final s in g.feedback) {
        switch (s) {
          case LetterState.correct:
            buffer.write('🟩');
            break;
          case LetterState.present:
            buffer.write('🟨');
            break;
          case LetterState.absent:
            buffer.write('⬛');
            break;
        }
      }
      buffer.writeln();
    }
    return buffer.toString().trim();
  }

  void _showStatsModal(BuildContext context) {
    final winRate = _played > 0 ? ((_wins / _played) * 100).toInt() : 0;

    showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(GameTokens.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'STATISTICS',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                ),
                const SizedBox(height: GameTokens.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatItem('Played', '$_played'),
                    _buildStatItem('Win %', '$winRate'),
                    _buildStatItem('Current Streak', '$_currentStreak'),
                    _buildStatItem('Max Streak', '$_maxStreak'),
                  ],
                ),
                const SizedBox(height: GameTokens.md),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.black54),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  void _showSettingsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(GameTokens.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Wordle Settings',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Divider(),
                    SwitchListTile(
                      title: const Text('Hard Mode'),
                      subtitle: const Text(
                        'Any revealed hints must be used in subsequent guesses',
                      ),
                      value: _state.hardMode,
                      onChanged: _state.guesses.isEmpty
                          ? (val) {
                              setSheetState(() {
                                _state = _state.toggleHardMode();
                              });
                              setState(() {});
                            }
                          : null,
                    ),
                    SwitchListTile(
                      title: const Text('Mute Sound Effects'),
                      value: SfxPlayer.instance.isMuted,
                      onChanged: (val) {
                        setSheetState(() {
                          SfxPlayer.instance.setMuted(val);
                        });
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
