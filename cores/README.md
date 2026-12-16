# One move in five languages

**English** · [Русский](README.ru.md) · [Back to the guide](../README.md)

All you need to follow the code is a text editor. To test the compiled modules with Node.js and Make, run `make check` from the project root.

## How the browser talks to an engine

Find three functions in [main.js](../web/main.js). `load` gets the module’s memory and calls `state()` for the starting address. `select` copies 260 bytes into the next engine’s memory. `tick` takes one direction from the queue, calls `step` and redraws the board.

| Offset from state() | Meaning | Initial value |
|---|---|---|
| 0 | Tail index, equal to length minus one | 2 |
| 1 | Direction (0 right, 1 down, 2 left, 3 up) | 0 |
| 2 | Food address | 92 |
| 3 | Food generator seed | 37 |
| 4…259 | Segment addresses from head to tail | 135, 134, 133, then zeros |

The return value of `step(0)` tells the browser what happened. A move returns 0, growth returns 1, a collision returns 2 and a win returns 3. The last two events stop the timer until the next game.

## From cell 135 to cell 136

The head starts in column 7 of row 8. The cell to its right is free. Keep the first two segments, shift them one byte to the right, then write the new head. The body now reads `[136, 135, 134]`.

| Version | Find the next cell and check the wall | Move the body and return |
|---|---|---|
| [C](game.c) | `step` reads `game.body[0]`. In `case 0`, check the remainder after division by 16, then add one | Loop backwards from `keep` to 1 to preserve the old cells. Write the head and return 0 when `!grow` |
| [C++](game.cpp) | `advance` adds `delta[0]`. A horizontal move must preserve the integer quotient after division by 16 | `contains` checks occupied cells. A backwards loop shifts the body. The `!grow` branch returns 0 |
| [Rust](game.rs) | `step` reads `g.body[0]`. The first `match` arm allows the move if the column is below 15 | `copy_within(..last, 1)` handles overlapping ranges. Write the head and return 0 when `!eat` |
| [WAT](game.wat) | `i32.load8_u` reads offset 4. Direction 0 adds one. A mask of 31 detects row changes | `memory.copy` shifts bytes from address 4 to 5. `i32.store8` writes the head. A zero growth flag gives 0 |
| [Hand-encoded Wasm](binary.py) | In `step`, bytes `41 04 2d 00 00` read the head. Address 260 holds the offset +1. `41 1f 71` applies the mask 31 | `fc 0a 00 00` copies memory, `3a 00 00` writes a byte and `41 00 0f` returns 0 on a normal move |

Both Rust builds use the same file. The `--cfg tiny` flag disables the standard library. In that build, the panic handler stops execution with the Wasm instruction `unreachable`.

### Why mask with 31?

XOR marks the bits that differ. For cells 7 and 8, `00111 XOR 01000 = 01111`. For 15 and 16, `01111 XOR 10000 = 11111`. The first pair changes only the column. The second crosses a row boundary. The mask `11111` keeps the four column bits and the lowest row bit. A separate check catches addresses outside 0…255.

### When can the head enter the tail cell?

The tail leaves its cell on a normal move, so the engine checks the first `length − 1` segments. On growth it keeps every segment. Compare the two tests for entering cell 18 in [check.mjs](../check.mjs). In the first, cell 18 is the tail. In the second, one more segment follows it.

After growth, the engine looks for food using `(5 × seed + 1) mod 256`. It repeats the calculation if the candidate is occupied. In the test, 27 produces 136 and then 169. The head just moved into 136, so the food goes to 169. A full board has no free cell, which is why the win check comes first.

## What travels between engines?

Fixed-size working state lets us look up any segment by index. Switching engines also copies the generator seed so the next food appears in the same place. In `checkSwitching`, one game stays on Rust while another switches modules before each move. The test compares the result and all 260 bytes after every command.

A saved game needs only four header bytes, the head address and two bits per link. [Packing](../experiments/packed.mjs) takes `5 + ceil((length − 1) / 4)` bytes. To find the tail in this representation, you have to follow every link from the head. Try the [four-link example](../experiments/README.md#packing-the-body) and look at the round-trip test in `checkVictory`.
