// Поле 16×16 занимает 768×768 пикселей. Масштаб на странице задаёт CSS.
const SIZE = 48

export function draw(canvas, game, showMemory) {
  const ctx = canvas.getContext('2d')
  const [last, direction, food] = game
  ctx.clearRect(0, 0, canvas.width, canvas.height)
  ctx.font = '22px monospace'
  ctx.textAlign = 'center'

  // Адрес клетки равен 16*y + x. В режиме памяти показываем его в hex.
  for (let cell = 0; cell < 256; cell++) {
    const x = (cell % 16) * SIZE
    const y = Math.floor(cell / 16) * SIZE
    ctx.fillStyle = '#deded5'
    ctx.fillRect(x, y, SIZE, 1)
    ctx.fillRect(x, y, 1, SIZE)
    if (showMemory) {
      ctx.fillStyle = '#96968d'
      ctx.fillText(cell.toString(16).padStart(2, '0'), x + 24, y + 32)
    }
  }

  for (let i = 0; i <= last; i++) {
    const cell = game[4 + i]
    const x = (cell % 16) * SIZE
    const y = Math.floor(cell / 16) * SIZE
    ctx.fillStyle = '#1b1b18'
    ctx.fillRect(x + 1, y + 1, 46, 46)
    ctx.fillStyle = '#fff'
    if (showMemory) ctx.fillText(i, x + 24, y + 32)
    else if (i === 0) {
      // Глаза поворачиваем вместе с головой вокруг центра клетки.
      ctx.save()
      ctx.translate(x + 24, y + 24)
      ctx.rotate(direction * Math.PI / 2)
      for (const dy of [-12, 5]) ctx.fillRect(6, dy, 7, 7)
      ctx.restore()
    }
  }

  // После победы последний адрес еды уже принадлежит голове.
  if (last === 255) return
  const x = (food % 16) * SIZE
  const y = Math.floor(food / 16) * SIZE
  ctx.fillStyle = '#f04214'
  if (showMemory) {
    ctx.fillRect(x + 1, y + 1, 46, 46)
    ctx.fillStyle = '#fff'
    ctx.fillText('*', x + 24, y + 32)
  } else {
    ctx.beginPath()
    ctx.arc(x + 24, y + 24, 18, 0, Math.PI * 2)
    ctx.fill()
  }
}
