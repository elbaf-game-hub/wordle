# 01 — Gameplay

## Rules summary

Guess the 5-letter word in six tries.

> Full rules: https://en.wikipedia.org/wiki/Wordle

## Controls

Tap on-screen QWERTY keys. Enter to submit. Backspace to delete. Hard-mode toggle in settings.

## Screen flow

1. Game (5×6 grid + keyboard + status)
2. Win (stats update + share button)
3. Lose (reveal answer + 'Play tomorrow' / 'New word')

## Difficulty

Daily word via date-based seed. Hard mode (must use revealed hints).

## Scoring

Win/loss tracked in stats: played, win %, current streak, max streak.

## State machine

The game moves through these states: **playing, won, lost**.

```
      ┌──────────────┐
      │   playing    │
      └──┬───┬───┬───┘
         │   │   │
         │   │   └──► won
         │   └──────► lost
```
