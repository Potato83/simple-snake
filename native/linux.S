.intel_syntax noprefix
.global _start
.text
_start:
frame:
    // Два символа на клетку. stosd пишет сразу две пары «точка, пробел».
    // Стек сохраняет внешний счётчик строк, пока rep расходует RCX.
    mov edi, offset board
    mov ecx, 16
row:
    mov eax, 0x202e202e
    push rcx
    mov ecx, 8
    rep stosd
    pop rcx
    mov al, 10
    stosb
    loop row

    // Сначала еда, затем голова и сегменты в обратном порядке до хвоста.
    mov al, [food]
    mov ah, '*'
    call pixel
    xor ebx, ebx
    mov bl, [last]
    mov ah, '@'
draw:
    mov al, [body+rbx]
    call pixel
    mov ah, 'o'
    dec ebx
    jns draw

    // В Linux x86-64 номер системного вызова лежит в RAX,
    // первые три аргумента — в RDI, RSI, RDX.
    mov eax, 1                  // write(1, screen, end-screen)
    mov edi, 1
    mov esi, offset screen
    mov edx, end-screen
    syscall

    mov eax, 35                 // nanosleep(&delay, NULL)
    mov edi, offset delay
    xor esi, esi
    syscall

    // make play ставит min 0 time 0. Если клавиш нет, read вернёт 0,
    // и step получит ноль в AL вместо старого значения из key.
    xor eax, eax                // read(0, &key, 1)
    xor edi, edi
    mov esi, offset key
    mov edx, 1
    syscall
    test eax, eax
    js done
    jz step
    mov al, [key]
    jmp step

pixel:
    // AL = номер клетки, AH = символ. К двум байтам на клетку
    // добавляем по одному байту перевода строки за каждый пройденный ряд.
    movzx edi, al
    shr edi, 4
    movzx edx, al
    mov [board+rdi+rdx*2], ah
    ret

done:
    mov eax, 60                 // exit(0)
    xor edi, edi
    syscall

#define B rbx
#define C rcx
#define S rsi
#define D rdi
#include "game.inc"
.space 256 - 3                  // Запас после трёх начальных сегментов.
delay: .quad 0, 220000000
key: .byte 0
screen: .ascii "\033[H\033[2JWASD  /  q quit\n"
board: .space 16*33
end:
