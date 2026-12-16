# Six ways to compute a move

**English** · [Русский](README.ru.md) · [Back to the guide](../README.md)

Where will the head be after one step? Will that cell be free? The five terminal experiments each return a single number. In the sixth experiment, you can inspect the next coordinates in the browser’s computed styles.

## Run from the project root

Choose one command. You’ll need Python 3 with `curses` and `sqlite3`, plus a terminal at least 32 columns wide and 19 rows tall. The Bash example requires Bash. The Verilog example requires `iverilog` and `vvp` from Icarus Verilog.

```sh
python3 experiments/play.py sql
python3 experiments/play.py bash
python3 experiments/play.py regex
python3 experiments/play.py bf
python3 experiments/play.py verilog
```

Leave the controls alone for the first three steps. The head `@` starts at 136 and moves right to eat `*` at 139. The score becomes `+1`. Use lowercase `w a s d` to steer and `q` to quit. The snake moves every 300 ms when idle and immediately on input.

Append `--test` to any command for automated checks. For example, `python3 experiments/play.py sql --test` prints `sql OK`. Run `make experiments` to check all five. The `check_moves` function in [play.py](play.py) tests four directions at each of 256 addresses, then checks two cases involving the tail.

## Is the tail an obstacle?

A cell’s address is `16*y + x`. Directions 0 through 3 are right, down, left and up. The segments run from head to tail. In both examples below, the head moves up from cell 17 to `17 − 16 = 1`.

| Before the move | Cells checked for collisions | Result |
|---|---|---|
| `[17, 16, 0, 1]` | `[17, 16, 0]` | `1` — the tail leaves |
| `[17, 16, 0, 1, 2]` | `[17, 16, 0, 1]` | `-1` — cell 1 stays occupied |

The [Python game loop](play.py) excludes the tail from the collision check. Food can appear only in an empty cell, so moving into the tail never causes growth. Python also handles input, prevents reversals, updates the body and score, places food and draws the board.

### SQLite, Bash and regular expressions

- [SQLite](step.sql) receives `head=17`, `d=3` and `body=',17,16,0,'`. The comparison `:d = 3` gives 1. The query subtracts it from y to get (1, 0) and returns a row containing address 1. If the body contains `,1,`, the `WHERE` clause drops the row. Python converts an empty result to `-1`.
- [Bash](step.sh) reads three fields per line. Run the command below without Python. Expect `1` and `-1` on separate lines. The commas keep the search for cell 1 from matching part of 17.
- The [regex function](play.py) encodes each coordinate as the position of a `#` in a 16-character string. With `head=17` and `d=3`, the y string changes from `.#..............` to `#...............`. Python combines the marker positions into address 1. A regular expression finds no duplicate address in `1,_,17,16,0,`, so the function returns 1. If the marker is at the edge and cannot move, it returns `-1`.

```sh
printf '%s\n' '17 3 ,17,16,0,' '17 3 ,17,16,0,1,' | bash experiments/step.sh
```

### Brainfuck on a seven-cell tape

[step.bf](step.bf) reads bytes. The first six for the same move are `1 1 0 0 0 1`. They represent x, y and four direction flags. Only the up flag is set, so the first two output bytes are `1 0`.

Python sends obstacles in triples of `1 x y`, adds points just beyond the edges of the board and ends the list with zero. The program subtracts the new head coordinates from each pair. It emits 1 if both differences are zero. For example, `1 1 0` describes an obstacle at cell 1 and produces a match. Python interprets the Brainfuck instructions and returns `-1` on any match. The tape uses seven bytes. The interpreter, input and output require additional space.

### Verilog and a 256-bit occupancy map

In [step.v](step.v), a set bit means the corresponding cell is occupied. For cells 17, 16 and 0, Python computes `(1 << 17) + (1 << 16) + 1` and sends the simulator `17 3 30001`. The last field is hexadecimal.

| Map | `occupied[1]` | Circuit output | Simulator output |
|---|---|---|---|
| `0x30001` | 0 | `dest=1, crash=0` | `1` |
| `0x30003` | 1 | `dest=1, crash=1` | `-1` |

The `step` module checks the fifth bit of each coordinate for a boundary crossing, then reads the occupancy bit at the new address. The `terminal` module translates between signals and lines of text. Python runs the `iverilog` compiler and the `vvp` simulator. You can try this without an FPGA board.

## CSS grid coordinates

Open the local [css.html](css.html) file in a browser that supports `:has()` and `@property`. Before pressing Start, inspect the computed properties of `.head` in the developer tools. The direction buttons and `w a s d` keys change them even before the game starts.

The head starts at 136, or (8, 8). CSS Grid lines start at one, so `--x` and `--y` both equal 9. The `:has()` selector picks the offset and `calc()` computes the next pair.

| Button | `--dx, --dy` | `--nextX, --nextY` | Address after subtracting one from each coordinate |
|---|---|---|---|
| → | 1, 0 | 10, 9 | 137 |
| ↑ | 0, −1 | 9, 8 | 120 |

Select right and press Start. JavaScript rejects reversals, reads the values with `getComputedStyle`, checks for collisions and updates the grid. After three steps to the right, the score becomes 1. JavaScript also runs the timer.

## Packing the body

[packed.mjs](packed.mjs) keeps the four header bytes and the head address. Each link between adjacent segments has four possible directions, so two bits are enough. For the body `[136, 135, 119, 118, 134]`, the address differences are `−1, −16, −1, +16`. Packing codes `2, 3, 2, 1` from the least significant bits upwards gives `01 10 11 10`, or 110.

Run this example with Node.js from the project root. The first line shows `[4, 0, 139, 37, 136, 110]` and the second shows the original array.

```sh
node --input-type=module <<'JS'
import {pack, unpack} from './experiments/packed.mjs'
const game = [4, 0, 139, 37, 136, 135, 119, 118, 134]
const snapshot = pack(game)
console.log([...snapshot])
console.log(unpack(snapshot))
JS
```

The snapshot takes `5 + ceil((length − 1) / 4)` bytes, ranging from 6 to 69. Unpacking follows the links in sequence and returns the header and active cells. The running engine reserves 260 bytes to leave room for growth.
