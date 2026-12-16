import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {pack, unpack} from './experiments/packed.mjs'

function load(file) {
  const module = new WebAssembly.Module(readFileSync(file))
  const {memory, state, step} = new WebAssembly.Instance(module).exports
  return {file, step, data: new Uint8Array(memory.buffer, state(), 260)}
}

const engines = process.argv.slice(2).map(load)
assert.equal(engines.length, 6)

// В примерах записаны только заголовок и занятые клетки.
// Остальная память не влияет на ход.
function check(start, direction, result, end = start) {
  for (const {file, step, data} of engines) {
    data.fill(0)
    data.set(start)
    assert.equal(step(direction), result, file)
    assert.deepEqual([...data.slice(0, end.length)], end, file)
  }
}

// Обычный шаг через середину строки и попытка развернуться.
const start = [2, 0, 92, 37, 135, 134, 133]
const afterRight = [2, 0, 92, 37, 136, 135, 134]
check(start, 0, 0, afterRight)
check(start, 2, 0, afterRight)
check([2, 2, 92, 37, 136, 137, 138], 2, 0, [2, 2, 92, 37, 135, 136, 137])

// При росте первый кандидат для еды (136) занят новой головой.
check([2, 0, 136, 27, 135, 134, 133], 0, 1, [3, 0, 169, 169, 136, 135, 134, 133])

// Войти в клетку 18 можно только в первом случае, когда хвост её покидает.
check([3, 3, 200, 0, 17, 33, 34, 18], 0, 0, [3, 0, 200, 0, 18, 17, 33, 34])
check([4, 3, 200, 0, 17, 33, 34, 18, 19], 0, 2)

// Удар о каждую из четырёх стен оставляет поле без изменений.
const offsets = [1, 16, -1, -16]
for (const [dir, head] of [15, 240, 16, 0].entries()) {
  const neck = head - offsets[dir]
  check([2, dir, 200, 0, head, neck, neck - offsets[dir]], dir, 2)
}

function checkSwitching() {
  // Отдельный экземпляр Rust играет всю партию. Второй игрок меняет
  // ядро перед каждым ходом, в том числе перед едой и сразу после неё.
  const reference = load(engines[0].file)
  reference.data.set(start)
  let previous = reference.data
  const moves = [0, 0, 0, 0, 0, 3, 3, 3, 0, 0, 0, 0]
  for (const [i, direction] of moves.entries()) {
    const engine = engines[i % engines.length]
    engine.data.set(previous)
    const result = reference.step(direction)
    assert.equal(engine.step(direction), result, engine.file)
    assert.deepEqual(engine.data, reference.data, engine.file)
    if (i === 7) assert.equal(result, 1)
    if (i === moves.length - 1) assert.equal(result, 2)
    previous = engine.data
  }
}

function checkVictory() {
  // Путь идёт по строкам в чередующихся направлениях. Перед каждым
  // шагом кладём еду прямо перед головой, пока не заполним поле.
  const path = Array.from({length: 256}, (_, i) => i & 16 ? i ^ 15 : i)
  let game = [2, 0, 3, 0, 2, 1, 0]
  for (let i = 3; i < 256; i++) {
    game[2] = path[i]
    const dir = i % 16 === 0 ? 1 : i & 16 ? 2 : 0
    const body = path.slice(0, i + 1).reverse()
    let seed = game[3]
    if (i < 255) {
      do seed = (seed * 5 + 1) % 256
      while (body.includes(seed))
    }
    const next = [i, dir, i < 255 ? seed : path[i], seed, ...body]
    check(game, dir, i === 255 ? 3 : 1, next)
    assert.deepEqual(unpack(pack(next)), next)
    game = next
  }
}

checkSwitching()
checkVictory()
console.log('6 ядер прошли проверки движения, роста, столкновений, смены ядра и победы')
