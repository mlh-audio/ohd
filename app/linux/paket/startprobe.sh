#!/bin/bash
# Startet ein AppImage auf einem Bildschirm, den es nur im Speicher gibt, und sieht nach, ob es nach 20 Sekunden noch läuft.
set -euo pipefail
export APPIMAGE_EXTRACT_AND_RUN=1 LIBGL_ALWAYS_SOFTWARE=1 HOME=$(mktemp -d)
code=0
timeout --signal=TERM 20 xvfb-run -a "$1" || code=$?
# 124 meldet timeout, wenn es das Programm selbst beenden musste. Alles andere heißt: vorher abgestürzt.
[ "$code" = 124 ] || { echo "Die App hat sich beendet, Code $code" >&2; exit 1; }
echo "Die App läuft"
