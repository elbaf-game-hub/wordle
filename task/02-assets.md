# 02 — Assets

All assets come from `package:game_assets`. The module declares a
path-dependency on it in `pubspec.yaml`. The wrapper's `game_assets`
package owns the actual files.

## Source of truth

- **Declarative YAML**: `game_hub_core/game_assets/tool/definitions/wordle.yaml`
- **Procedural Python**: `game_hub_core/game_assets/tool/generate_tiles.py`
- **Regenerate**:
  ```bash
  cd game_hub_core/game_assets
  python3 tool/generate_svgs.py
  python3 tool/generate_tiles.py
  ```

## Core SVG assets

These are the visual primitives the page must reference. The table
maps each to a file under `game_assets/assets/svg/wordle/`.

| File | Size | Purpose |
| --- | --- | --- |
| `tile_empty.svg` | 56x56 | Idle guess slot, dark outline |
| `tile_filled.svg` | 56x56 | Filled but not yet evaluated |
| `tile_correct.svg` | 56x56 | Correct position (green) |
| `tile_present.svg` | 56x56 | Wrong position (yellow) |
| `tile_absent.svg` | 56x56 | Not in word (grey) |
| `key_<a-z>_idle.svg` | 44x58 | Keyboard key, 26 letters |
| `key_<a-z>_correct.svg` | 44x58 | Keyboard key, green |
| `key_<a-z>_present.svg` | 44x58 | Keyboard key, yellow |
| `key_<a-z>_absent.svg` | 44x58 | Keyboard key, grey |
| `key_<a-z>_unused.svg` | 44x58 | Keyboard key, never pressed |

## Fonts

System default (system serif for share emoji grid).

## Extra assets (bundled in this module)

- `assets/data/word_list.json` — ~3000 common 5-letter words, ~3 KB
- `assets/data/answers.json` — ~2300 curated answer words

These ship inside this module (not in `game_assets`) because they're
specific to this game. Register them in `pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/data/
```

## How the page loads an asset

```dart
import 'package:flutter_svg/flutter_svg.dart';

SvgPicture.asset(
  'assets/svg/wordle/<file>.svg',
  package: 'game_assets',
  width: 48,
)
```

## Asset budget

- **Hard cap**: total `assets/` in this module ≤ 200 KB
  (CI step in `game_hub_wrapper/.github/workflows/ci.yml`).
- This module's known usage: see sizes in the table above.
