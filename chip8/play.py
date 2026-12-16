"""Интерпретатор команд CHIP-8, которые использует snake.ch8."""
import curses
import random
import sys
import time
from pathlib import Path


def draw(screen, pixels):
    # Один знак терминала представляет пару пикселей по вертикали.
    for row in range(0, 32, 2):
        line = ''
        for col in range(32):
            top = (col, row) in pixels
            bottom = (col, row + 1) in pixels
            line += ' ▀▄█'[top + 2 * bottom]
        screen.addstr(row // 2, 0, '|' + line + '|')
    screen.refresh()


def run(screen, rom):
    screen.nodelay(True)
    keys = {curses.KEY_RIGHT: 6, curses.KEY_DOWN: 8, curses.KEY_LEFT: 4, curses.KEY_UP: 2}

    # В CHIP-8 есть 4 КиБ памяти, 16 байтовых регистров V0…VF,
    # указатель I для данных и отдельный счётчик команд PC.
    mem = bytearray(4096)
    pc = 0x200
    mem[pc:pc + len(rom)] = rom
    v = bytearray(16)
    addr = delay = 0
    key = None
    pixels = set()

    while True:
        # Например, 0x638A даёт op = 6, x = 3, byte = 0x8A.
        # После чтения PC уже указывает на следующую инструкцию.
        inst = mem[pc] * 256 + mem[pc + 1]
        pc += 2
        op = inst >> 12
        x, y = (inst >> 8) & 15, (inst >> 4) & 15
        byte = inst & 255

        if inst == 0x00E0:
            pixels.clear()
        elif op == 1:
            target = inst & 0xFFF
            if target == pc - 2:  # В ROM переход на себя означает конец игры.
                return
            pc = target
        elif op in (3, 4, 5):
            # 3 и 5 пропускают команду при равенстве, 4 при неравенстве.
            other = byte if op in (3, 4) else v[y]
            if (v[x] == other) == (op in (3, 5)):
                pc += 2
        elif op == 6:
            v[x] = byte
        elif op == 7:
            v[x] = (v[x] + byte) & 255
        elif op == 8:
            # Младшие четыре бита выбирают арифметическую или логическую операцию.
            i, j = v[x], v[y]
            match inst & 15:
                case 0:
                    v[x] = j
                case 2:
                    v[x] = i & j
                case 3:
                    v[x] = i ^ j
                case 4:
                    v[x], v[15] = (i + j) & 255, i + j > 255
                case 5:
                    v[x], v[15] = (i - j) & 255, i >= j
                case 6:
                    v[x], v[15] = i >> 1, i & 1
                case _:
                    raise ValueError(hex(inst))
        elif op == 0xA:
            addr = inst & 0xFFF
        elif op == 0xC:
            v[x] = random.randrange(256) & byte
        elif op == 0xD:
            # Спрайт меняет каждый отмеченный пиксель на противоположный.
            # Если хотя бы один пиксель погас, VF получает единицу.
            v[15] = 0
            for row in range(inst & 15):
                for bit in range(8):
                    if mem[addr + row] & (128 >> bit):
                        p = (v[x] + bit, v[y] + row)
                        v[15] |= p in pixels
                        pixels.symmetric_difference_update([p])
        elif op == 0xE and byte == 0xA1:
            if v[x] != key:
                pc += 2
        elif op == 0xF and byte == 0x1E:
            addr += v[x]
        elif inst == 0xF055:
            mem[addr] = v[0]
        elif inst == 0xF065:
            v[0] = mem[addr]
        elif op == 0xF and byte == 0x15:
            # Игра запускает таймер сразу после отрисовки полного кадра.
            delay = v[x]
            key = None
            draw(screen, pixels)
        elif op == 0xF and byte == 7:
            # Этой ROM достаточно одного тика при каждом чтении таймера.
            if delay:
                time.sleep(1 / 60)
                delay -= 1
                k = screen.getch()
                if k == ord('q'):
                    return
                key = keys.get(k, key)
            v[x] = delay
        else:
            raise ValueError(hex(inst))


if __name__ == '__main__':
    curses.wrapper(run, Path(sys.argv[1]).read_bytes())
