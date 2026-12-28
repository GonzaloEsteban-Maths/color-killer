#!/bin/bash
# Una medida de rendimiento. Uso: GODOT=... bash audit/medir.sh archivo opciones...
f=$1; shift
"$GODOT" --path . --windowed --resolution 1920x1094 --disable-vsync --audio-driver Dummy -s res://audit/rendimiento.gd -- "$@" "salida=$(pwd -W)/audit/datos/rend_$f.json" 2>&1 | grep -E " enem |SCRIPT ERROR"
