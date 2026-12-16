// Флаг --cfg tiny отключает std. Правила игры в обеих сборках одинаковы.
#![cfg_attr(tiny, no_std)]

#[cfg(tiny)]
#[panic_handler]
fn panic(_: &core::panic::PanicInfo) -> ! {
    core::arch::wasm32::unreachable()
}

// Порядок полей должен совпадать с C. Первый сегмент — голова,
// последний лежит по индексу last, даже если длина достигла 256.
#[repr(C)]
struct Game {
    last: u8,
    dir: u8,
    food: u8,
    seed: u8,
    body: [u8; 256],
}

static mut GAME: Game = Game { last: 0, dir: 0, food: 0, seed: 0, body: [0; 256] };

#[no_mangle]
pub extern "C" fn state() -> *mut u8 {
    (&raw mut GAME).cast()
}

#[no_mangle]
pub extern "C" fn step(request: u8) -> u32 {
    // У экземпляра Wasm один поток, нет импортов и повторного
    // входа в step. JavaScript обращается к памяти только между вызовами.
    let g = unsafe { &mut *(&raw mut GAME) };
    // Разворот меняет только бит со значением 2. Продолжаем прежний курс.
    let dir = if request ^ g.dir == 2 { g.dir } else { request };
    let h = g.body[0];
    let head = match dir {
        0 if h % 16 < 15 => h + 1,
        1 if h < 240 => h + 16,
        2 if h % 16 > 0 => h - 1,
        3 if h >= 16 => h - 16,
        _ => return 2,
    };

    // Диапазон ..last исключает уходящий хвост. При росте он остаётся.
    let eat = head == g.food;
    let last = g.last as usize + eat as usize;
    if last > 255 || g.body[..last].contains(&head) { return 2; }

    // Области перекрываются. copy_within сохраняет порядок сегментов.
    g.body.copy_within(..last, 1);
    g.body[0] = head;
    g.dir = dir;
    g.last = last as u8;
    if !eat { return 0; }
    if last == 255 { return 3; }

    // Явное переполнение u8 даёт одинаковый результат во всех режимах.
    loop {
        g.seed = g.seed.wrapping_mul(5).wrapping_add(1);
        if !g.body[..=last].contains(&g.seed) {
            g.food = g.seed;
            return 1;
        }
    }
}
