#!/bin/sh
# Starttest für Linux: startet Manta im Container auf einem virtuellen
# Bildschirm (Xvfb), wartet, macht ein Bildschirmfoto und prüft, ob das
# Programm noch läuft. Nichts davon berührt den echten Desktop.
#
#   scripts/linux-smoke.sh                 -> target/smoke/start.png, start.log
#   scripts/linux-smoke.sh name [Ordner]   -> target/smoke/name.png, name.log
#
# Umgebungsvariablen:
#   SMOKE_WAIT   Sekunden bis zum Foto (Vorgabe 12)
#   SMOKE_BIN    Programm im Container (Vorgabe /work/target/debug/manta)
#   SMOKE_LANG   Sprache, z. B. de_DE.UTF-8 (Vorgabe en_US.UTF-8)
#   SMOKE_SCREEN Bildschirm des virtuellen X-Servers (Vorgabe 1400x900x24)
#   SMOKE_PRE    Shell-Befehle vor dem Start (z. B. Einstellungen ablegen)
#   SMOKE_KEYS   Shell-Befehle nach dem Start, vor dem Foto (xdotool …)
#
# Ende 0: Programm lief bis zum Foto. Ende 1: vorher beendet (siehe Log).
set -eu
cd "$(dirname "$0")/.."
NAME=${1:-start}
DIR=${2:-/work/examples}
mkdir -p target/smoke
exec scripts/linux-docker.sh sh -c '
    export HOME=/tmp/smoke-home XDG_RUNTIME_DIR=/tmp/smoke-run
    mkdir -p "$HOME" "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
    export LANG="${SMOKE_LANG:-en_US.UTF-8}" LC_ALL="${SMOKE_LANG:-en_US.UTF-8}"
    Xvfb :99 -screen 0 "${SMOKE_SCREEN:-1400x900x24}" -nolisten tcp >/dev/null 2>&1 &
    sleep 2
    export DISPLAY=:99
    eval "${SMOKE_PRE:-:}"
    RUST_BACKTRACE=1 "${SMOKE_BIN:-/work/target/debug/manta}" "$2" >"/work/target/smoke/$1.log" 2>&1 &
    PID=$!
    sleep "${SMOKE_WAIT:-12}"
    eval "${SMOKE_KEYS:-:}"
    import -window root "/work/target/smoke/$1.png"
    if kill -0 $PID 2>/dev/null; then
        kill $PID 2>/dev/null || true
        echo "smoke $1: läuft, Foto target/smoke/$1.png"
    else
        echo "smoke $1: Programm hat sich beendet, siehe target/smoke/$1.log" >&2
        exit 1
    fi
' sh "$NAME" "$DIR"
