# Snake is all you need · x86

**English** · [Русский](README.ru.md) · [Back to the guide](../README.md)

Two CPU modes share the rules in [game.inc](game.inc). The preprocessor selects registers of the appropriate width. Each position takes one byte. Its high four bits give the row and its low four bits give the column.

The body runs **from tail to head**. Including the direction, food and head index, the state takes up to 259 bytes. After growth, the game advances the food address by 73 until it finds a free cell. Since 73 and 256 are coprime, this sequence visits every cell.

## Run

From the project root on Linux x86-64, run `make -C native test` with GNU Make, GCC and GNU binutils. GCC runs the preprocessor and assembler. Support for i386 object files is enough to build the 16-bit version without multilib libraries.

- `make -C native play` runs the Linux ELF file in a terminal of at least 33 columns and 18 rows. The shell uses `stty` to temporarily disable echo and line buffering. The game uses direct system calls without libc. The head appears as `@` and food as `*`. A collision or a full board ends the program.
- `make -C native bios` starts the 512-byte boot sector in `qemu-system-i386` as a read-only floppy image. The game uses the BIOS clock and keyboard services and writes to VGA text memory. Look for red food and a bright head. After the game stops, press any key to restart.

Use lowercase `w`, `a`, `s` and `d` to steer. Press `q` to stop. Both versions take a step about every 220 ms. Hitting a wall ends the game. The snake ignores reversals and can enter the cell its tail just left.

## Trace a move

1. Open [linux.S](linux.S) or [boot.S](boot.S). Both start at `_start`, draw the board in `frame` and pass the pressed key or zero to `step`.
2. Find `step` in [game.inc](game.inc). The head starts at `0x88` facing right. With no input, it passes `0x89` and `0x8a` and eats at `0x8b` on the third move. The `grow` branch adds a fourth segment. Then `place` selects `0xd4`, which is `0x8b + 73`.
3. Run `make -C native test`. The Linux test feeds the program `addq`. The game ignores the attempted reversal and displays `o o o @`. The BIOS checks verify the size and signature of the sector.

For a manual check, run `make -C native play`, let the snake hit the wall and repeat the command. The new game should start with three segments. Press `w` to turn up and `q` to quit. The shell restores terminal settings through an `EXIT` trap. Compare the output of `stty -g` before and after the game.

## File sizes

Compare the builds with `wc -c native/snake native/boot.bin`. The ELF file includes headers. The padded boot sector ends in the signature bytes `55 aa`. Both files include input and output code. The measurements exclude the BIOS and emulator.

In QEMU 7.2.22 with SeaBIOS, the read-only floppy image booted, the snake grew at cell 139 and stopped against the right wall at 143. Pressing Enter started a new game with three segments and the head at 136.
