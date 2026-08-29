import 'package:flutter/material.dart';
import 'package:game_module/game_module.dart';

import 'wordle_page.dart';

GameModule get wordleModule => const _WordleModule();

class _WordleModule implements GameModule {
  const _WordleModule();

  @override
  GameDescriptor get descriptor => const GameDescriptor(
        id: 'wordle',
        name: 'Wordle',
        description: 'Guess the word in six tries.',
        icon: Icons.spellcheck_outlined,
        color: Color(0xFF6AAA64),
        build: _buildPage,
      );

  static Widget _buildPage(BuildContext context) => const WordlePage();
}
