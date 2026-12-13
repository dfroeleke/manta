#!/bin/sh
# Führt einen Befehl in der Linux-Bauumgebung aus (packaging/linux/Dockerfile).
#
#   scripts/linux-docker.sh cargo check --workspace
#   scripts/linux-docker.sh cargo build -p manta
#
# Läuft mit der eigenen Benutzerkennung, damit target/ nicht root gehört.
# Cargos Zwischenspeicher liegt in target/.cargo-home (von git ignoriert).
#
# Der Benutzer bekommt im Container einen Eintrag in /etc/passwd (Name
# "manta"): ssh, bash und die Tests rund ums Terminal brauchen einen Namen
# und ein Home zur Kennung. --init räumt beendete Kindprozesse ab, sonst
# bleiben sie als Zombies stehen und Tests sehen sie als "läuft noch".
set -eu
cd "$(dirname "$0")/.."
IMAGE=manta-linux-build
docker build -q -t "$IMAGE" packaging/linux >/dev/null
STATE=target/.cargo-home
mkdir -p "$STATE/xdg-run"
chmod 700 "$STATE/xdg-run"
printf 'root:x:0:0:root:/root:/bin/bash\nmanta:x:%s:%s:Manta:/work/%s:/bin/bash\n' \
    "$(id -u)" "$(id -g)" "$STATE" > "$STATE/passwd"
printf 'root:x:0:\nmanta:x:%s:\n' "$(id -g)" > "$STATE/group"
# LINUX_FUSE=1 gibt dem Container, was zwei Gruppen von Tests brauchen:
# - /dev/fuse und CAP_SYS_ADMIN für GVfs, das eingebundene SMB-Freigaben
#   über FUSE zeigt (crates/vfs/tests/smb_samba.rs);
# - Namensräume und pivot_root für bubblewrap, die Plugin-Sandbox
#   (crates/plugin/src/sandbox): Dockers AppArmor- und seccomp-Profil
#   verbieten beides.
# Das lockert die Abschottung des Containers, deshalb nur auf Wunsch.
FUSE=
if [ "${LINUX_FUSE:-}" = 1 ]; then
    FUSE="--device /dev/fuse --cap-add SYS_ADMIN --security-opt apparmor=unconfined --security-opt seccomp=unconfined --security-opt systempaths=unconfined"
fi
# LINUX_DOCKER_SOCKET=1 reicht den Docker-Socket des Rechners durch, für
# die Tests der Docker-Anbindung gegen echte Container. Sie starten und
# löschen dabei eigene Container auf dem Rechner, deshalb nur auf Wunsch.
SOCKET=
if [ "${LINUX_DOCKER_SOCKET:-}" = 1 ] && [ -S /var/run/docker.sock ]; then
    SOCKET="-v /var/run/docker.sock:/var/run/docker.sock --group-add $(stat -c %g /var/run/docker.sock) -e MANTA_TEST_CONTAINERS=1"
fi
# shellcheck disable=SC2086
exec docker run --rm --init $FUSE $SOCKET ${LINUX_DOCKER_ARGS:-} \
    --user "$(id -u):$(id -g)" \
    -v "$PWD":/work -w /work \
    -v "$PWD/$STATE/passwd":/etc/passwd:ro \
    -v "$PWD/$STATE/group":/etc/group:ro \
    -e CARGO_HOME="/work/$STATE" \
    -e HOME="/work/$STATE" \
    -e USER=manta -e LOGNAME=manta \
    -e XDG_RUNTIME_DIR="/work/$STATE/xdg-run" \
    -e CARGO_TERM_COLOR=never \
    -e SMOKE_WAIT -e SMOKE_BIN -e SMOKE_LANG -e SMOKE_PRE -e SMOKE_KEYS -e SMOKE_SCREEN \
    "$IMAGE" "$@"
