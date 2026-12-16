"""Пять способов вычислить следующий адрес головы."""
import argparse
import curses
from pathlib import Path
import random
import re
import sqlite3
import subprocess
import tempfile

HERE = Path(__file__).parent
db = sqlite3.connect(':memory:')
sql = (HERE / 'step.sql').read_text()


def regex(head, d, body):
    # Положение # в каждой строке задаёт одну координату головы.
    def ruler(n):
        return '.' * n + '#' + '.' * (15 - n)

    axes = [ruler(head % 16), ruler(head // 16)]
    old, new = (r'#\.', '.#') if d < 2 else (r'\.#', '#.')
    axis = d % 2  # 0 для горизонтального движения, 1 для вертикального
    axes[axis], moved = re.subn(old, new, axes[axis])
    if not moved:
        return -1
    dest = axes[0].index('#') + 16 * axes[1].index('#')
    # Первая группа запоминает адрес, обратная ссылка ищет его в теле.
    return -1 if re.match(r'(\d+),.*?,\1,', f'{dest},_{body}') else dest


# В Brainfuck комментарии состоят из любых символов кроме восьми команд.
# Один раз сопоставляем открывающие и закрывающие скобки для всех ходов.
code = re.sub(r'[^<>.,+\[\]\-]', '', (HERE / 'step.bf').read_text())
jumps = {}
stack = []
for i, op in enumerate(code):
    if op == '[':
        stack.append(i)
    if op == ']':
        j = stack.pop()
        jumps[i], jumps[j] = j, i


def bf(head, d, occupied):
    x, y = head % 16, head // 16
    # После координат идут флаги направлений. Ровно один равен единице.
    data = [x, y, *(i == d for i in range(4))]
    for n in occupied:
        data.extend((1, n % 16, n // 16))
    # Четыре точки за границей проверяют выход из строки или столбца.
    # Значение −1 в байтовой ячейке превращается в 255.
    for a, b in [(255, y), (16, y), (x, 255), (x, 16)]:
        data.extend((1, a, b))
    data.append(0)  # конец списка препятствий
    out = interpret(data)
    # Два байта координат, затем по одному флагу совпадения на препятствие.
    return -1 if any(out[2:]) else out[0] + 16 * out[1]


def interpret(data):
    stream = iter(data)
    out = []
    cells = bytearray(7)
    p = pc = 0  # номер ячейки на ленте и номер текущей команды
    while pc < len(code):
        op = code[pc]
        if op == '>':
            p += 1
        elif op == '<':
            p -= 1
        elif op == '+':
            cells[p] = (cells[p] + 1) % 256
        elif op == '-':
            cells[p] = (cells[p] - 1) % 256
        elif op == ',':
            cells[p] = next(stream)
        elif op == '.':
            out.append(cells[p])
        elif op == '[' and not cells[p]:
            pc = jumps[pc]
        elif op == ']' and cells[p]:
            pc = jumps[pc]
        pc += 1
    return out


def step(snake, d):
    # Хвост освобождается, если нет роста. Еда на хвосте появиться не может.
    head, occupied = snake[0], snake[:-1]
    if engine == 'bf':
        return bf(head, d, occupied)
    if engine == 'verilog':
        # Один установленный бит на занятую клетку.
        body = format(sum(1 << n for n in occupied), 'x')
    else:
        body = ',' + ','.join(map(str, occupied)) + ','
    if engine == 'regex':
        return regex(head, d, body)
    if engine == 'sql':
        row = db.execute(sql, dict(head=head, d=d, body=body)).fetchone()
        return row[0] if row else -1
    # Bash и симулятор Verilog обмениваются с Python строками.
    print(head, d, body, file=process.stdin, flush=True)
    return int(process.stdout.readline())


def play(screen):
    curses.curs_set(0)
    snake, d, food = [136, 135, 134], 0, 139
    while True:
        screen.erase()
        screen.addstr(0, 0, f'{engine}  +{len(snake)-3}')
        for n in range(256):
            if n == snake[0]:
                c = '@'
            elif n in snake:
                c = '#'
            else:
                c = '*' if n == food else '.'
            screen.addstr(n // 16 + 1, n % 16 * 2, c)
        if food is None:
            result = 'WIN'
            break
        screen.addstr(17, 0, 'WASD / Q')
        screen.timeout(300)
        k = screen.getch()
        if k == ord('q'):
            return
        if 0 <= k < 256 and k in b"dsaw":
            turn = b'dsaw'.index(k)
            # У противоположных направлений номера отличаются на два.
            if (turn - d) % 4 != 2:
                d = turn
        dest = step(snake, d)
        if dest < 0:
            result = 'GAME OVER'
            break
        snake.insert(0, dest)
        if dest != food:
            snake.pop()
        else:
            free = list(set(range(256)) - set(snake))
            food = random.choice(free) if free else None
    screen.addstr(17, 0, result + ' / any key')
    screen.timeout(-1)
    screen.getch()


def check_moves():
    for n in range(256):
        x, y = n % 16, n // 16
        walls = [x == 15, y == 15, x == 0, y == 0]
        for d, delta in enumerate([1, 16, -1, -16]):
            expected = -1 if walls[d] else n + delta
            assert step([n, 0], d) == expected, (n, d)

    # В обоих случаях идём вверх из 17 в 1. В первом случае 1 — хвост,
    # во втором — предпоследний сегмент, который останется на месте.
    assert step([17, 16, 0, 1], 3) == 1
    assert step([17, 16, 0, 1, 2], 3) == -1
    print(engine, 'OK')


parser = argparse.ArgumentParser()
parser.add_argument('engine', choices=['sql', 'bash', 'regex', 'bf', 'verilog'])
parser.add_argument('--test', action='store_true')
args = parser.parse_args()
engine = args.engine
with tempfile.TemporaryDirectory() as tmp:
    process = None
    if engine in ('bash', 'verilog'):
        cmd = ['bash', HERE / 'step.sh']
        if engine == 'verilog':
            target = Path(tmp) / 'step'
            subprocess.run(['iverilog', '-DTERMINAL', '-o', target, HERE / 'step.v'], check=True)
            cmd = ['vvp', target]
        process = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
    try:
        if args.test:
            check_moves()
        else:
            curses.wrapper(play)
    finally:
        if process:
            process.stdin.close()
            process.wait()
