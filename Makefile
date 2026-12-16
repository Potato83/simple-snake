# Сравниваем две сборки одного исходника с одинаковой оптимизацией.
RUST_OPT = z
RUST = rustc --edition 2021 --target wasm32-unknown-unknown --crate-type cdylib -C opt-level=$(RUST_OPT) -C panic=abort -C lto -C strip=symbols
CLANG = clang --target=wasm32 -Oz -nostdlib -ffreestanding -Wl,--no-entry,--export=state,--export=step,--strip-all
MODULES = $(addprefix web/,rust.wasm tiny.wasm c.wasm cpp.wasm wat.wasm binary.wasm)

.PHONY: all test dev size native check
all: $(MODULES)
web/rust.wasm: cores/game.rs
	$(RUST) $< -o $@
web/tiny.wasm: cores/game.rs
	$(RUST) --cfg tiny $< -o $@
web/c.wasm: cores/game.c
	$(CLANG) $< -o $@
web/cpp.wasm: cores/game.cpp
	$(CLANG) -std=c++17 $< -o $@
web/wat.wasm: cores/game.wat
	wat2wasm $< -o $@
web/binary.wasm: cores/binary.py
	python3 $< > $@.tmp && mv $@.tmp $@

# Для игры и проверки готовых файлов компиляторы не требуются.
dev:
	python3 -m http.server 8000 --bind 127.0.0.1 --directory web
# Размер веб-версии и платформенных файлов считаем раздельно.
size: all native chip8
	wc -c web/*
	wc -c native/snake native/boot.bin chip8/snake.ch8
	wc -lc cores/game.* cores/binary.py
	@for f in $(MODULES); do printf "%s gzip: " $$f; gzip -nc9 $$f | wc -c; done

# test обновляет модули, check запускает уже собранные.
test: all
check test:
	node check.mjs $(MODULES)

native:
	$(MAKE) -C native

.PHONY: chip8 experiments
chip8: chip8/snake.ch8
chip8/snake.ch8: chip8/rom.py
	python3 $< > $@.tmp && mv $@.tmp $@
experiments:
	for engine in sql bash regex bf verilog; do python3 experiments/play.py $$engine --test || exit 1; done
