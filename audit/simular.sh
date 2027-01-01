#!/bin/bash
# Lanza una lista de partidas, 8 a la vez. Cada linea: nombre tipos sitio nivel semilla carta
G="${GODOT:-godot}"; export G
uno(){ "$G" --headless --fixed-fps 60 --audio-driver Dummy --path . -s res://audit/simular.gd -- nombre=$1 tipos=$2 sitio=$3 nivel=$4 semilla=$5 carta=$6 "salida=$(pwd -W)/audit/datos/sim_$1_$3_$4_$5_$6.json" 2>&1 | grep -E "GANA|PIERDE|SCRIPT ERROR"; }
export -f uno
mkdir -p audit/datos
xargs -P 8 -L 1 bash -c 'uno "$@"' _
