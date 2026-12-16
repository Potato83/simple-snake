# Snake is all you need

**English** · [Русский](README.ru.md) · [Project ideas](TODO.md#english)

One game of Snake, six WebAssembly engines. Start in Rust, pick up your first point in C and finish in hand-encoded Wasm. You can switch mid-game because every engine reads the same 260 bytes of state.

[Play](#play) · [Trace a move](#your-first-move) · [Try an exercise](#exercises) · [Build](#build) · [Compare sizes](#measurements) · [Explore other platforms](#other-platforms)

## Play

Run this command from the project root with Python 3, then open [127.0.0.1:8000](http://127.0.0.1:8000). All six compiled modules are included in `web/`.

```sh
python3 -m http.server 8000 --bind 127.0.0.1 --directory web
```

With GNU Make, use `make dev`. On Windows, you can replace `python3` with `py -3`. Press Ctrl+C to stop the server.

| Action | Controls |
|---|---|
| Start, pause or resume | Space or tap the board |
| Turn | Arrow keys, WASD or swipe |
| Switch engines mid-game | E or select a row in the table |
| Show cell addresses | M or Memory |
| Reset | R or Reset |

![Memory view of the 16×16 board. The snake occupies cells marked 0, 1 and 2. An asterisk marks the food.](docs/memory.png)

## Your first move

Press **M** before you start. Each free cell shows a hexadecimal address. The first digit gives the row and the second gives the column, both starting at zero. The head, marked **0**, starts at `0x87`. That’s `8 × 16 + 7 = 135`. One step to the right takes it to `0x88`.

```text
Address         0x85  0x86  0x87  0x88
Before             2     1     0     ·
After              ·     2     1     0

                tail index  direction  food  seed  head → tail
Before                   2          0    92    37  135 134 133
After step(0)            2          0    92    37  136 135 134
```

The first byte stores the **index** of the tail. A three-segment snake has a tail index of 2. Find `start` and `afterRight` in [check.mjs](check.mjs) to see how the tests use these two states.

For your first point, move five cells right to column `c`, then three up to `0x5c`. Pause and press **E**. Check that the score and the snake’s position stay the same.

## Exercises

### 1. Slow the game down

With the server running, change `STEP_MS` from 185 to 370 in [web/main.js](web/main.js). Save and reload. The snake should cover about half the distance in the same time. Restore 185 when you’re done. JavaScript sets the pace, while each Wasm call advances the game by one tick.

### 2. Test a move to the left across the middle of a row

You’ll need Node.js and Make to test the included binaries. In [check.mjs](check.mjs), find the test with the head at 136 and direction 2. Cover the expected result and write down the state after moving from column 8 to 7. Run `make check`.

<details>
<summary>Answer and follow-up exercise</summary>

```js
check([2, 2, 92, 37, 136, 137, 138], 2, 0, [2, 2, 92, 37, 135, 136, 137])
```

The head stays on row 8. Move the example up one row by subtracting 16 from all three segment addresses before and after the move. Add this case beside the original and run `make check` again. Try an incorrect head address to see the test fail, then restore the correct value.

</details>

### 3. Compare implementations

| Read | Look for |
|---|---|
| [web/main.js](web/main.js) → [web/board.js](web/board.js) | How the browser queues input and draws the next frame on the canvas |
| [One move in five languages](cores/README.md) | How C, C++, Rust, WAT and raw Wasm bytes express the same move |
| [check.mjs](check.mjs) | How a game played on one engine compares with a game that switches every tick |
| [experiments/packed.mjs](experiments/packed.mjs) | How four links between adjacent segments fit into one byte |

The guides are available in English and Russian. Source comments are in Russian.

## Build

To rebuild the engines, install GNU Make, Python 3, rustc with the `wasm32-unknown-unknown` target, Clang with `wasm-ld` and WABT’s `wat2wasm`. With rustup, add the target using `rustup target add wasm32-unknown-unknown`. The tests use Node.js.

```sh
make -B
make test
```

`make -B` forces a rebuild of all six modules. For routine edits, `make test` rebuilds outdated modules before running the tests. To build just the C engine, run `make web/c.wasm`. See the [Makefile](Makefile) for the full set of rules.

## Measurements

The reference build ran on CachyOS Linux x86-64 on December 16, 2026 with rustc 1.100.1, Clang and wasm-ld 23.1.5, WABT 1.0.39, Python 3.14 and gzip 1.15. All sizes are in bytes. Source sizes include comments. For hand-encoded Wasm, the source is the Python generator.

| Engine | Source | Wasm | gzip -9 |
|---|---:|---:|---:|
| [Rust](cores/game.rs) | 2,342 | 811 | 488 |
| [Rust no_std](cores/game.rs) | Same file | 804 | 484 |
| [C](cores/game.c) | 2,317 | 486 | 321 |
| [C++17](cores/game.cpp) | 2,090 | 466 | 329 |
| [WAT](cores/game.wat) | 3,106 | 336 | 242 |
| [Hand-encoded Wasm](cores/binary.py) | 2,974 | 309 | 242 |

On Linux x86-64, `make size` reports file sizes, source line counts and compressed module sizes. It also builds the native programs and CHIP-8 ROM, so you’ll need GCC, GNU binutils and gzip. Each module is compressed separately with the filename and timestamp omitted.

| Measurement | Bytes | What it covers |
|---|---:|---|
| All Wasm modules | 3,212 | Six implementations of the rules |
| Entire web directory | 13,242 | Modules, HTML, CSS and JavaScript. The screenshot lives outside the game |
| State per engine | 260 | Four header bytes and space for 256 segments. Wasm linear memory is larger |
| Packed snapshot | 6–69 | Header, head position and two bits per link |

The earlier game totaled 738,020 bytes. Images accounted for 467,169 bytes, audio for 95,399, fonts for 117,384 and license texts for 13,435. Removing these assets accounts for most of the reduction. These figures exclude the browser and compilers.

**Change one compiler flag.** Run `make -B test RUST_OPT=3`, then `wc -c web/rust.wasm web/tiny.wasm`. Restore size optimization with `make -B test RUST_OPT=z`. Both builds passed the same tests. Level 3 produced 1,294 and 1,287 bytes. Level z produced 811 and 804. This experiment measures file size only.

## Other platforms

Run the commands from the project root. Each guide explains the tools and walks through a move.

| Platform | Run | What to explore |
|---|---|---|
| [Linux x86-64](native/README.md) | `make -C native play` | Direct system calls without libc in a 1,912-byte ELF file |
| [x86 BIOS](native/README.md) | `make -C native bios` | A 512-byte boot sector including padding, running in QEMU |
| [CHIP-8](chip8/README.md) | `make chip8 && python3 chip8/play.py chip8/snake.ch8` | A 256-byte ROM with a separate Python interpreter |
| [SQL, Bash, regex, Brainfuck, Verilog](experiments/README.md) | `python3 experiments/play.py sql` | Movement and collision checks inside a shared Python game loop |
| [CSS](experiments/css.html) | Open the local file in a browser | CSS computes coordinates. JavaScript manages input and state |

These examples handle timing, input and food placement independently. The ELF, sector and ROM sizes exclude the operating system, BIOS and emulators. Run `make -C native test` for the native checks and `make experiments` with Icarus Verilog installed for the five terminal experiments.

## License

The code and learning materials are available under the [MIT License](LICENSE). Keep the copyright and permission notices in copies or substantial portions of the software.
