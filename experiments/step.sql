-- В SQLite истинное сравнение даёт 1, ложное — 0.
WITH next(x, y) AS (
  SELECT (:head % 16) + (:d = 0) - (:d = 2),
         (:head / 16) + (:d = 1) - (:d = 3)
)
SELECT x + 16*y FROM next
WHERE x BETWEEN 0 AND 15 AND y BETWEEN 0 AND 15
  -- Ищем адрес целиком. Запятые отличают клетку 13 от клетки 135.
  AND instr(:body, printf(',%d,', x + 16*y)) = 0;
