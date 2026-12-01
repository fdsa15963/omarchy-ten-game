# Ten Game

Ten Game is a number-merging puzzle for the Omarchy Quattro bar. Open it from the **10** icon and merge tiles on a 5×5 board until you reach 10.

The plugin follows the active Omarchy theme and animation setting. Its interface is available in English, Traditional Chinese (Taiwan), Simplified Chinese, Japanese, Korean, Spanish, French, German, and Brazilian Portuguese.

## Requirements

Verified with Omarchy 4.5.0 and its bundled Quickshell 0.3.2. The plugin uses Omarchy's QML components and needs no additional runtime packages. Games run offline and are held in memory until the shell unloads the widget.

## Installation


```sh
omarchy plugin add https://github.com/fdsa15963/omarchy-ten-game.git --enable
```

Follow the prompts to pick a position in the bar and click **10** to play.

## Controls

| Control | Action |
| --- | --- |
| Click a tile | Increase its value by 1 |
| Arrow keys | Select a tile |
| Enter or Space | Increase the selected tile's value by 1 |
| Esc | Close the panel |
| New game | Start a fresh board |

Each move costs one heart. When three or more equal tiles touch horizontally or vertically, they merge into one tile worth one more and restore one heart, up to five. A tile showing 9 can only be raised by merging. The game ends when a 10 appears or when you run out of hearts after the move finishes.

## Removal

```sh
omarchy plugin remove io.github.fdsa15963.ten-game
```

Confirm removal in the prompt. To hide the widget and keep it installed, run `omarchy plugin disable io.github.fdsa15963.ten-game`.

## Development

From the repository root, validate the manifest:

```sh
omarchy plugin validate .
```

The desktop plugin implements the classic mode of [Ten Game on mrxl.win](https://mrxl.win/app/tengame).

## License

Ten Game is released under the [MIT License](LICENSE).
