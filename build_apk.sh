#!/usr/bin/env bash
# Script para compilar el APK de EXODUS en local
set -e

echo "=== EXODUS: Compilando APK para Android (Godot 4.7) ==="
mkdir -p build/android

GODOT_BIN=""
if command -v godot &> /dev/null; then
    GODOT_BIN="godot"
elif [ -f "/usr/local/bin/godot" ]; then
    GODOT_BIN="/usr/local/bin/godot"
else
    echo "ERROR: No se encontró 'godot' en el sistema."
    echo "Asegúrate de instalar Godot 4.7 y tener configurado el Android SDK."
    exit 1
fi

echo "Exportando en modo headless a build/android/exodus.apk..."
$GODOT_BIN --headless --export-release "Android" build/android/exodus.apk || $GODOT_BIN --headless --export-debug "Android" build/android/exodus.apk

echo "¡Compilación exitosa! Archivo generado en: build/android/exodus.apk"
