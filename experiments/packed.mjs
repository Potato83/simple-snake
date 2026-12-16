// От головы к хвосту каждый следующий сегмент лежит в одной из четырёх
// соседних клеток. Код связи — индекс разности адресов в этой таблице.
const deltas = [1, 16, -1, -16] // вправо, вниз, влево, вверх

export function pack(game) {
  const links = game[0] // длина минус один
  const snapshot = new Uint8Array(5 + Math.ceil(links / 4))
  snapshot.set(game.slice(0, 5)) // заголовок и адрес головы

  // Четыре связи на байт, от младших битов к старшим.
  for (let i = 0; i < links; i++) {
    const link = deltas.indexOf(game[5 + i] - game[4 + i])
    const offset = 5 + Math.floor(i / 4)
    snapshot[offset] |= link << (2 * (i % 4))
  }
  return snapshot
}

export function unpack(snapshot) {
  const game = Array.from(snapshot.slice(0, 5))
  for (let i = 0; i < game[0]; i++) {
    const offset = 5 + Math.floor(i / 4)
    const link = (snapshot[offset] >> (2 * (i % 4))) & 3
    // Адрес следующего сегмента зависит от уже восстановленного адреса.
    game.push(game[4 + i] + deltas[link])
  }
  return game
}
