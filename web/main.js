import {draw} from './board.js'

// Первое упражнение — удвойте интервал, чтобы замедлить игру вдвое.
const STEP_MS = 185
const START = [2, 0, 92, 37, 135, 134, 133] // хвост, курс, еда, генератор, тело
const ENGINES = [
  ['Rust', 'rust'], ['Rust no_std', 'tiny'], ['C', 'c'],
  ['C++', 'cpp'], ['WAT', 'wat'], ['Wasm binary', 'binary']
]

const $ = selector => document.querySelector(selector)
const canvas = $('canvas')
const play = $('#play')
const view = $('#view')
const turns = []
let engines, current, game, timer, done
let showMemory = false

// У каждого модуля своя память. Узнаём адрес структуры у самого ядра.
async function load([name, file]) {
  const response = await fetch(file + '.wasm')
  if (!response.ok) throw Error(file)
  const bytes = await response.arrayBuffer()
  const {instance} = await WebAssembly.instantiate(bytes)
  const {memory, state, step} = instance.exports
  const data = new Uint8Array(memory.buffer, state(), 260)

  const button = document.createElement('button')
  const label = document.createElement('span')
  label.textContent = name
  button.append(label, bytes.byteLength)
  return {button, step, data}
}

function select(engine) {
  // Сначала переносим партию, затем меняем ссылку. Таймер и очередь
  // поворотов принадлежат странице и переживают смену ядра.
  if (game) engine.data.set(game)
  current = engine
  game = engine.data
  for (const e of engines) e.button.setAttribute('aria-pressed', e === engine)
}

function render() {
  const score = game[0] - START[0]
  $('#score').textContent = String(score).padStart(3, '0')
  draw(canvas, game, showMemory)
}

function tick() {
  // За шаг берём один поворот. Если очередь пуста, сохраняем курс.
  const direction = turns.shift() ?? game[1]
  const result = current.step(direction)
  render()
  if (result >= 2) {
    done = true
    pause(result === 2 ? 'Over · Retry' : 'Won · Retry')
  }
}

function pause(label = 'Resume') {
  clearInterval(timer)
  timer = null
  play.textContent = label
}

function reset() {
  pause('Start')
  done = false
  turns.length = 0
  game.fill(0)
  game.set(START)
  render()
}

function toggle() {
  if (timer) return pause()
  if (done) reset()
  play.textContent = 'Pause'
  timer = setInterval(tick, STEP_MS)
}

function steer(direction) {
  if (done) reset()
  if (!timer) toggle()
  // Чётные направления горизонтальны, нечётные вертикальны.
  // Второй поворот сравниваем с первым, даже если он ещё не выполнен.
  const previous = turns.at(-1) ?? game[1]
  if (turns.length < 2 && previous % 2 !== direction % 2) turns.push(direction)
}

function onKey(event) {
  if (event.ctrlKey || event.altKey || event.metaKey) return
  const key = event.code
  const keys = ['ArrowRight', 'ArrowDown', 'ArrowLeft', 'ArrowUp', 'KeyD', 'KeyS', 'KeyA', 'KeyW']
  const index = keys.indexOf(key)
  if (index < 0 && !['KeyE', 'Space', 'KeyR', 'KeyM'].includes(key)) return
  event.preventDefault()
  if (event.repeat) return
  if (index >= 0) steer(index % 4)
  else if (key === 'KeyE') select(engines[(engines.indexOf(current) + 1) % engines.length])
  else if (key === 'Space') toggle()
  else if (key === 'KeyR') reset()
  else if (key === 'KeyM') view.click()
}

function connectControls() {
  play.disabled = false
  play.onclick = toggle
  $('#reset').onclick = reset
  view.onclick = () => {
    showMemory = !showMemory
    view.setAttribute('aria-pressed', showMemory)
    view.textContent = showMemory ? 'Board [M]' : 'Memory [M]'
    render()
  }
  document.onkeydown = onKey
  document.onvisibilitychange = () => { if (document.hidden && timer) pause() }

  // Короткое касание работает как пробел. Для свайпа выбираем длинную ось.
  let start
  canvas.onpointerdown = event => {
    start = event
    canvas.setPointerCapture(event.pointerId)
  }
  canvas.onpointerup = event => {
    if (start?.pointerId !== event.pointerId) return
    const x = event.clientX - start.clientX
    const y = event.clientY - start.clientY
    start = null
    if (Math.max(Math.abs(x), Math.abs(y)) < 12) toggle()
    else if (Math.abs(x) > Math.abs(y)) steer(x > 0 ? 0 : 2)
    else steer(y > 0 ? 1 : 3)
  }
}

try {
  engines = await Promise.all(ENGINES.map(load))
  for (const engine of engines) {
    $('nav').append(engine.button)
    engine.button.onclick = () => select(engine)
  }
  select(engines[0])
  reset()
  connectControls()
  $('#info').textContent = 'E switches engines without restarting.'
} catch (error) {
  $('#info').textContent = 'Could not load Wasm. Run make dev and open localhost:8000.'
  console.error(error)
}
