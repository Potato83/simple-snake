# Snake for CHIP-8

**English** · [Русский](README.ru.md) · [Back to the guide](../README.md)

Build and run the ROM from the project root. You’ll need Make, Python 3.10 or later, curses and a UTF-8 terminal of at least 35 columns and 17 rows.

```sh
make chip8
python3 chip8/play.py chip8/snake.ch8
```

Use the arrow keys to turn and `q` to quit. The interpreter returns to the terminal on a collision or a full board.

## What fits in 256 bytes?

[rom.py](rom.py) assembles the program from two-byte CHIP-8 instructions. The ROM has 250 bytes of code, two zero bytes and two sprites of two bytes each. [play.py](play.py) loads those 256 bytes at address `0x200`. The interpreter, display memory and body array at `0x300` are separate from the ROM.

## Trace the first move

1. Near the start of [rom.py](rom.py), `0x6487` sets register V4 to the head address `0x87`, row 8 and column 7. The next two segments occupy `0x86` and `0x85`. Register V2 holds the tail index, 2.
2. With no keys pressed, V1 stays at zero. Instruction `0x3100` skips the jump to `down`. Column 7 is clear of the right wall, so `0x7401` adds one to V4.
3. At `check`, the new head at `0x88` has yet to reach the food at `0x8A`. The `shift` loop copies `0x86` into the tail slot and `0x87` into the neck slot. After the head is written, the bytes read `88 87 86`.
4. On the third move, `0x5430` detects that V4 equals V3. Instruction `0x7201` increments V2. The loop retains an extra cell and the snake grows.

To see growth on the first move, replace `0x638A` with `0x6388` in `rom.py`. Build a separate ROM **from the chip8 directory**.

```sh
python3 rom.py > first-bite.ch8
python3 play.py first-bite.ch8
```

The second frame should show four segments. To double the delay from 12 to 24 ticks, replace `0x600C` with `0x6018`.

## Run in another emulator

Load `snake.ch8` in classic CHIP-8 mode with a 64×32 display and start address `0x200`. Use virtual keys `6` for right, `8` for down, `4` for left and `2` for up. The board occupies the left half of the screen. At game over the processor jumps to the same instruction at `0x2F8`.

The included interpreter implements the instructions needed by the game. It displays the left half of the screen, uses the last arrow pressed in each frame and counts down the timer on reads. A conventional emulator runs the timer independently of the instructions. Hold a direction key until the game polls it.

### Compatibility notes

Tests with `typescript-chip8` 1.0.0 on default settings covered startup, up and down turns, an attempted reversal at the start, growth and a wall collision. A headless test used `createCpu()`, `load()`, `io.keyDown()` and `cycle()` until the program reached its self-jump. Loading the package on Node.js 26 required adding `.js` to its relative imports. This emulator decrements the timer after each instruction, so game speed depends on the rate of calls to `cycle()`.

In this emulator, `9xy0` incorrectly skips an instruction when the registers are equal. The ROM uses an equivalent sequence built from `5xy0` and a jump. At `check`, equal V4 and V3 skip the jump to `keep` and allow `0x7201` to run. When the registers differ, the jump to `keep` leaves the length unchanged.
