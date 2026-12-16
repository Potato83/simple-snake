.PHONY: all play bios test
all: snake boot.bin

snake: linux.o
	ld -z noseparate-code -s -o $@ $<

boot.bin: boot.o
	ld -m elf_i386 -Ttext 0x7c00 -o boot.elf $<
	objcopy -O binary -j .text boot.elf $@

linux.o: linux.S game.inc
	$(CC) -c $< -o $@

boot.o: boot.S game.inc
	$(CC) -m32 -c $< -o $@

play: snake
	@mode=$$(stty -g) && trap 'stty "$$mode"' EXIT && stty -echo -icanon min 0 time 0 && ./snake

bios: boot.bin
	qemu-system-i386 -drive file=boot.bin,format=raw,if=floppy,readonly=on -boot a

test: all
	test "$$(wc -c < boot.bin)" = 512
	test "$$(tail -c 2 boot.bin | od -An -tx1 | tr -d ' ')" = 55aa
	printf addq | ./snake | grep -q 'o o o @'
