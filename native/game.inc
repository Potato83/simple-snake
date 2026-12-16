// Один шаг для Linux и BIOS. На входе в AL символ клавиши или 0.
// Макросы B, C, S, D задают ширину регистров для адресов и счётчиков.
// Номер клетки = 16*y + x. Для хода прибавляем к нему смещение из AH.
step:
    cmp al, 'q'
    je done
    mov ah, -16
    cmp al, 'w'
    je turn
    mov ah, 16
    cmp al, 's'
    je turn
    mov ah, -1
    cmp al, 'a'
    je turn
    mov ah, 1
    cmp al, 'd'
    je turn

forward:
    mov ah, [direction]
turn:
    // У противоположных направлений сумма равна нулю. Игнорируем разворот.
    mov al, [direction]
    add al, ah
    jz forward
    mov [direction], ah

    // last хранит индекс головы. Обнуляем старшие биты перед записью в BL.
    xor B, B
    mov bl, [last]
    mov al, [body+B]
    cmp ah, 1
    je horizontal
    cmp ah, -1
    jne vertical

horizontal:
    // XOR показывает изменившиеся биты. При горизонтальном ходе
    // изменение номера строки (старшие 4 бита) означает удар о стену.
    mov dl, al
    add al, ah
    xor dl, al
    test dl, 0xf0
    jnz done
    jmp moved

vertical:
    // Байт хранит результат по модулю 256. Переход вниз в строку 0
    // или вверх в строку 15 возможен только при выходе за границу.
    add al, ah
    cmp ah, 16
    jne up
    cmp al, 16
    jb done
    jmp moved
up:
    cmp al, 240
    jae done

moved:
    cmp al, [food]
    je grow
    // Сдвигаем массив к началу. Хвост освобождает клетку до проверки,
    // поэтому змейка может войти в неё на этом же шаге.
    mov S, offset body+1
    mov D, offset body
    mov C, B
    rep movsb
    call contains
    je done
    mov [body+B], al
    jmp frame

grow:
    // При росте хвост остаётся на месте. Индекс 255 заполняет поле.
    inc bl
    mov [last], bl
    mov [body+B], al
    cmp bl, 255
    je done
    inc B                       // Для поиска нужен размер, равный last + 1.
place:
    // Нечётный шаг взаимно прост с 256 и гарантирует обход всех клеток.
    add al, 73
    call contains
    je place
    mov [food], al
    jmp frame

// Ищем AL в первых B байтах body. После repne scasb флаг ZF
// равен 1 при совпадении. ret сохраняет флаг для je в месте вызова.
contains:
    mov D, offset body
    mov C, B
    repne scasb
    ret

#ifdef __x86_64__
.data
#else
// После остановки BIOS-версия копирует эти шесть байт в рабочую область.
initial:   .byte 1, 2, 0x8b, 0x86, 0x87, 0x88
#endif
direction: .byte 1
last:      .byte 2
food:      .byte 0x8b
body:      .byte 0x86, 0x87, 0x88  // От хвоста до головы.
