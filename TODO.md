# Ideas for Snake is all you need

[English](#english) · [Русский](#русский)

## English

[Back to the guide](README.md)

These are ideas for future contributions. Each item includes a way to check the result.

### Explore a move

- [ ] **Single step.** While paused, advance one tick and highlight the bytes that changed. Show how moving into the departing tail differs from hitting the body.
- [ ] **Source viewer.** Open the selected engine’s source beside the board without losing the current game. Load the source only when requested.
- [ ] **Replay.** Save the starting state and the direction applied on each tick. Replay the same moves on all six engines and report the first byte that differs.

### Compare implementations

- [ ] **Ring buffer.** Add a version that moves the head and tail indices. Compare the number of bytes written per tick for snakes of length 3, 64 and 200.
- [ ] **Memory layout.** Show the same position as a list of cells, a 256-bit occupancy map and a packed snapshot. Explain which formats preserve segment order.

### Make the project easier to run

- [ ] **GitHub Actions.** Build from source and run the shared tests on a clean runner. Record tool versions and file sizes in the run summary.
- [ ] **GitHub Pages.** Publish the contents of `web/` and link to the game from both guides. Check that the six modules load under the repository URL.

## Русский

[К учебнику](README.ru.md)

Это идеи для будущих доработок. У каждой есть способ проверить результат.

### Разобрать ход

- [ ] **Пошаговый режим.** На паузе выполнить один ход и подсветить изменившиеся байты. Показать разницу между входом в уходящий хвост и столкновением с телом.
- [ ] **Просмотр исходников.** Открывать код выбранного ядра рядом с полем с сохранением партии. Загружать исходник только по запросу.
- [ ] **Повтор партии.** Сохранить начальное состояние и направление на каждом шаге. Воспроизвести партию на шести ядрах и показать первый байт, в котором результаты разошлись.

### Сравнить реализации

- [ ] **Кольцевой буфер.** Добавить версию со смещением индексов головы и хвоста. Сравнить число записанных за ход байтов для змейки длиной 3, 64 и 200 клеток.
- [ ] **Устройство памяти.** Представить одну позицию списком клеток, картой занятости на 256 бит и упакованным снимком. Показать, какие форматы сохраняют порядок сегментов.

### Упростить запуск

- [ ] **GitHub Actions.** Собирать проект из исходников и запускать общие тесты в чистом окружении. Выводить версии инструментов и размеры файлов в отчёте.
- [ ] **GitHub Pages.** Опубликовать содержимое `web/` и добавить ссылку на игру в обе версии учебника. Проверить загрузку шести модулей по адресу репозитория.
