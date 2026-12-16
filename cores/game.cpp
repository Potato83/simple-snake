using Byte = unsigned char;

struct Game {
    // В памяти находятся только поля. Методы размер состояния не увеличивают.
    Byte last, dir, food, seed;
    Byte body[256];

    bool contains(Byte cell, unsigned count) const {
        for (auto p = body; p != body + count; ++p)
            if (*p == cell) return true;
        return false;
    }

    int advance(unsigned d) {
        // 0 и 2, 1 и 3 — пары противоположных направлений.
        if ((d ^ dir) == 2) d = dir;
        constexpr int delta[] = {1, 16, -1, -16};
        if (d >= 4) return 2;
        unsigned next = body[0] + delta[d];
        // В unsigned шаг за верхнюю границу даёт большое число.
        // Горизонтальный шаг может остаться в диапазоне, сменив строку.
        bool horizontal = (d & 1) == 0;
        if (next >= 256 || (horizontal && next / 16 != body[0] / 16)) return 2;

        // До проверки столкновения решаем, освободится ли хвост.
        bool grow = next == food;
        unsigned end = last + grow;
        if (end > 255 || contains(next, end)) return 2;

        // Сдвигаем тело от хвоста к голове и записываем новый адрес.
        for (unsigned i = end; i; --i) body[i] = body[i - 1];
        body[0] = next;
        dir = d;
        last = end;
        if (!grow) return 0;
        if (end == 255) return 3;

        // Ищем свободную клетку только после роста, пока на поле есть место.
        do seed = seed * 5 + 1;
        while (contains(seed, end + 1));
        food = seed;
        return 1;
    }
};

// Снаружи C++ и C видны под одними именами без кодирования типов в имени.
static Game game;
extern "C" Game *state() { return &game; }
extern "C" int step(unsigned d) { return game.advance(d); }
