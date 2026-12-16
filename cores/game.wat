(module
  (memory (export "memory") 1)
  (func (export "state") (result i32) i32.const 0)

  ;; Проверяем n клеток с конца. Смещение последней равно 4 + (n − 1).
  (func $occupied (param $cell i32) (param $n i32) (result i32)
    (loop $scan
      (if (i32.eq (i32.load8_u offset=3 (local.get $n)) (local.get $cell))
        (then (return (i32.const 1))))
      (br_if $scan (local.tee $n (i32.sub (local.get $n) (i32.const 1)))))
    i32.const 0)

  (func (export "step") (param $d i32) (result i32)
    (local $head i32) (local $next i32) (local $grow i32) (local $keep i32)
    (if (i32.eq (i32.xor (local.get $d) (i32.const 2)) (i32.load8_u (i32.const 1)))
      (then (local.set $d (i32.load8_u (i32.const 1)))))
    (local.set $head (i32.load8_u (i32.const 4)))

    ;; Младший бит направления задаёт ось, следующий — знак смещения.
    (local.set $next (select (i32.const 16) (i32.const 1)
                             (i32.and (local.get $d) (i32.const 1))))
    (if (i32.and (local.get $d) (i32.const 2))
      (then (local.set $next (i32.sub (i32.const 0) (local.get $next)))))
    (local.set $next (i32.add (local.get $head) (local.get $next)))
    (if (i32.gt_u (local.get $next) (i32.const 255)) (then (return (i32.const 2))))
    ;; При переходе через боковую стену меняются все пять младших битов.
    ;; Для 7 → 8 меняются только четыре, поэтому маска равна 31.
    (if (i32.eq (i32.and (i32.xor (local.get $next) (local.get $head)) (i32.const 31))
                (i32.const 31))
      (then (return (i32.const 2))))

    ;; Без роста последнюю клетку исключаем из проверки столкновения.
    (local.set $grow (i32.eq (local.get $next) (i32.load8_u (i32.const 2))))
    (local.set $keep (i32.add (i32.load8_u (i32.const 0)) (local.get $grow)))
    (if (call $occupied (local.get $next) (local.get $keep))
      (then (return (i32.const 2))))
    ;; Сдвиг вправо на байт освобождает адрес 4 для новой головы.
    (memory.copy (i32.const 5) (i32.const 4) (local.get $keep))
    (i32.store8 (i32.const 4) (local.get $next))
    (i32.store8 (i32.const 1) (local.get $d))
    (if (i32.eqz (local.get $grow)) (then (return (i32.const 0))))
    (i32.store8 (i32.const 0) (local.get $keep))
    (if (i32.eq (local.get $keep) (i32.const 255)) (then (return (i32.const 3))))

    (local.set $next (i32.load8_u (i32.const 3)))
    ;; Оставляем младший байт и повторяем, пока адрес занят.
    (loop $spawn
      (local.set $next
        (i32.and (i32.add (i32.mul (local.get $next) (i32.const 5)) (i32.const 1))
                 (i32.const 255)))
      (br_if $spawn (call $occupied (local.get $next) (i32.add (local.get $keep) (i32.const 1)))))
    (i32.store8 (i32.const 2) (local.get $next))
    (i32.store8 (i32.const 3) (local.get $next))
    i32.const 1))
