typedef unsigned char byte;

// Общий формат всех ядер. last — индекс хвоста, поэтому длина равна last + 1.
static struct {
    byte last, dir, food, seed;
    byte body[256];  // От головы к хвосту, адрес клетки равен 16*y + x.
} game;

void *state(void) { return &game; }

static int occupied(byte cell, int count) {
    for (int i = 0; i < count; ++i)
        if (game.body[i] == cell) return 1;
    return 0;
}

// Результат шага — 0 (движение), 1 (рост), 2 (столкновение), 3 (победа).
int step(int dir) {
    // У противоположных направлений отличается только второй бит.
    if ((dir ^ game.dir) == 2) dir = game.dir;
    int next = game.body[0];
    switch (dir) {
        case 0:  // Вправо. Переход с 15 на 16 уже сменил бы строку.
            if (next % 16 == 15) return 2;
            ++next;
            break;
        case 1:  // Вниз
            if (next >= 240) return 2;
            next += 16;
            break;
        case 2:  // Влево
            if (next % 16 == 0) return 2;
            --next;
            break;
        case 3:  // Вверх
            if (next < 16) return 2;
            next -= 16;
            break;
        default: return 2;
    }

    // Сколько старых клеток останется? При росте сохраняем и хвост.
    int grow = next == game.food;
    int keep = game.last + grow;
    if (keep > 255 || occupied(next, keep)) return 2;

    // Копируем с конца, чтобы не затереть ещё не прочитанный сегмент.
    for (int i = keep; i != 0; --i) game.body[i] = game.body[i - 1];
    game.body[0] = next;
    game.last = keep;
    game.dir = dir;
    if (!grow) return 0;
    if (keep == 255) return 3;

    // Присваивание в byte оставляет младшие 8 бит. За цикл генератор
    // обходит все 256 адресов, включая последнюю свободную клетку.
    do game.seed = game.seed * 5 + 1;
    while (occupied(game.seed, keep + 1));
    game.food = game.seed;
    return 1;
}
