.intel_syntax noprefix
.code16
.global _start

// VGA 80×25. Одна строка занимает 160 байт, клетка — два символа.
// Отступы в 4 строки и 24 столбца ставят поле по центру экрана.
.equ board_origin, 4*160 + 24*2

_start:
    // BIOS загружает сектор по адресу 0x7c00. Стек растёт вниз от него.
    xor ax, ax
    mov ss, ax
    mov sp, 0x7c00
    mov ds, ax
    mov es, ax
    // movsb читает DS:SI и пишет ES:DI. cld включает прямой обход.
    mov si, offset initial
    mov di, offset direction
    mov cx, 6
    cld
    rep movsb

    mov ax, 3                   // Текстовый видеорежим.
    int 0x10

frame:
    // ES направляем в видеопамять. В каждом слове младший байт —
    // символ (0x20, пробел), старший — атрибут цвета (0x10, синий фон).
    push 0xb800
    pop es
    mov di, board_origin
    mov ax, 0x1020
    mov dx, 16
row:
    mov cx, 32
    rep stosw
    add di, 160 - 32*2          // Остаток строки за пределами поля.
    dec dx
    jnz row

    mov al, [food]
    mov ah, 0x40
    call pixel
    xor bx, bx
    mov bl, [last]
    mov ah, 0x70
draw:
    mov al, [body+bx]
    call pixel
    mov ah, 0x30
    dec bx
    jns draw

    // Возвращаем ES для работы с телом змейки в game.inc.
    push ds
    pop es

    // BIOS INT 1Ah выдаёт счётчик времени в CX:DX. Четыре тика
    // при частоте около 18,2 Гц соответствуют задержке 220 мс.
    xor ah, ah
    int 0x1a
    mov si, dx
wait_tick:
    xor ah, ah
    int 0x1a
    sub dx, si
    cmp dx, 4
    jb wait_tick

    // Функция 1 проверяет очередь без ожидания, функция 0 забирает клавишу.
    mov ah, 1
    int 0x16
    jz idle
    xor ah, ah
    int 0x16
    jmp step
idle:
    xor ax, ax
    jmp step

pixel:
    // AL = 16*y + x, AH = цвет. Смещение клетки = 160*y + 4*x.
    mov dl, al
    and dl, 15
    xor dh, dh
    shl dx, 2
    and ax, 0xfff0
    mov di, ax
    and di, 0xf0
    imul di, di, 10
    add di, dx
    add di, board_origin
    mov al, 32
    stosw
    stosw
    ret

done:
    // Блокирующее чтение запускает новую партию после нажатия клавиши.
    xor ax, ax
    int 0x16
    jmp _start

#define B bx
#define C cx
#define S si
#define D di
#include "game.inc"

// Во время игры тело может занять остаток сектора и память за 0x7dff.
// На диске последние два байта сектора — сигнатура 55 aa.
.org 510
.word 0xaa55
