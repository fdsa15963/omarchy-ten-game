# Ten Game

Ten Game is a number-merging puzzle for the Omarchy Quattro bar. Open it from the **10** icon to play Classic, Endless, or Breakthrough on a 5×5 board.

The plugin follows the active Omarchy theme and animation setting. Its interface is available in English, Traditional Chinese (Taiwan), Simplified Chinese, Japanese, Korean, Spanish, French, German, and Brazilian Portuguese.

## Requirements

Verified with Omarchy 4.5.0 and its bundled Quickshell 0.3.2. The plugin uses Omarchy's QML components and needs no additional runtime packages. Games run offline. Each mode saves its current board and best score locally. Best scores update when a game ends.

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

Each move costs one heart. When three or more equal tiles touch horizontally or vertically, they merge into one tile worth one more and restore one heart, up to five.

Open the gear in the game header to switch game modes, change animation speed, or choose between a dropdown panel and a separate window.

| Mode | Rules |
| --- | --- |
| Classic | Raise 9 by merging. Reach 10 to win. |
| Endless | Tap 9 to make 10. Play until the board is full of 10s or hearts run out. |
| Breakthrough | Tap or merge tiles to keep raising their value until hearts run out. |

Breakthrough changes tile colors every five levels starting at 10. The first time you cross each threshold, the tile briefly lights up when animations are enabled.

## Removal

```sh
omarchy plugin remove io.github.fdsa15963.ten-game
```

Confirm removal in the prompt. To hide the widget and keep it installed, run `omarchy plugin disable io.github.fdsa15963.ten-game`.

## License

Ten Game is released under the [MIT License](LICENSE).
