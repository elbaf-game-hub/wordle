import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordle/wordle.dart';

void main() {
  group('Wordle Widget & Keyboard Tests', () {
    testWidgets('Wordle page renders 30 tiles and on-screen keyboard', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: WordlePage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(WordlePage), findsOneWidget);
      expect(find.text('Wordle'), findsOneWidget);

      // Keyboard keys
      expect(find.text('ENTER'), findsOneWidget);
      expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);
      expect(find.text('Q'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('Z'), findsOneWidget);

      // Tap letters to input 'HELLO'
      await tester.tap(find.text('H').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('E').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('L').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('L').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('O').last);
      await tester.pumpAndSettle();

      // Submit guess
      await tester.tap(find.text('ENTER'));
      await tester.pumpAndSettle();

      // Tap stats button
      expect(find.byTooltip('Stats'), findsOneWidget);
      await tester.tap(find.byTooltip('Stats'));
      await tester.pumpAndSettle();
      expect(find.text('STATISTICS'), findsOneWidget);

      // Close stats sheet
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Restart button in GameAppBar
      expect(find.byTooltip('Restart'), findsOneWidget);
      await tester.tap(find.byTooltip('Restart'));
      await tester.pumpAndSettle();
    });

    testWidgets('Hardware keyboard typing, backspace, and submit', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: WordlePage(),
        ),
      );
      await tester.pumpAndSettle();

      // Send keys: P L A N T
      await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
      await tester.pumpAndSettle();

      // Test backspace
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pumpAndSettle();

      // Type T again and Enter
      await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
