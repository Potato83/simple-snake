#!/usr/bin/env bash
# Одна строка на ход. Сначала голова и направление, затем тело без хвоста.
while read -r head direction occupied; do
    x=$((head % 16))
    y=$((head / 16))
    case $direction in
        0) ((x++)) ;;
        1) ((y++)) ;;
        2) ((x--)) ;;
        3) ((y--)) ;;
    esac
    next=$((16*y + x))
    # При x=16 адрес попал бы в начало следующей строки. Проверяем обе оси.
    if ((x < 0 || x > 15 || y < 0 || y > 15)) || [[ $occupied == *",$next,"* ]]; then
        next=-1
    fi
    echo "$next"
done
