#!/bin/sh
# Die drei Prüfbefehle des Linux-Ports im Container, mit allen Servertests:
# SMB über GVfs (braucht FUSE), S3 als Pflicht, danach Docker gegen echte
# Container (startet und löscht eigene Container auf diesem Rechner).
#
#   scripts/linux-check.sh            fmt, clippy, alle Tests
#   scripts/linux-check.sh --quick    ohne FUSE und Docker-Socket (SMB- und
#                                     Docker-Tests gegen echte Server entfallen)
#
# Ausgaben: target/linux-clippy.log, target/linux-test.log. Ende 0: alles grün.
set -u
cd "$(dirname "$0")/.."
mkdir -p target
QUICK=${1:-}
if [ "$QUICK" != --quick ]; then
    export LINUX_FUSE=1
fi
export LINUX_DOCKER_ARGS="${LINUX_DOCKER_ARGS:-} -e MANTA_S3_TEST_REQUIRE=1"
bad=0
scripts/linux-docker.sh cargo fmt --all --check || { echo "fmt: FEHLER"; bad=1; }
scripts/linux-docker.sh cargo clippy --workspace --all-targets -- -D warnings \
    > target/linux-clippy.log 2>&1 || { echo "clippy: FEHLER (target/linux-clippy.log)"; bad=1; }
scripts/linux-docker.sh cargo test --workspace --no-fail-fast \
    > target/linux-test.log 2>&1 || { echo "test: FEHLER (target/linux-test.log)"; bad=1; }
# Die Docker-Tests gegen echte Container laufen für sich: MANTA_TEST_CONTAINERS
# gilt sonst auch für die Oberflächentests der App, die mit nachgestellten
# Containern arbeiten und dann den echten Docker-Dienst fragen würden.
if [ "$QUICK" != --quick ]; then
    LINUX_DOCKER_SOCKET=1 scripts/linux-docker.sh cargo test -p manta-vfs --test docker \
        >> target/linux-test.log 2>&1 || { echo "docker-test: FEHLER (target/linux-test.log)"; bad=1; }
fi
grep -E "^test result" target/linux-test.log |
    awk '{p+=$4; f+=$6; i+=$8} END {print "Tests: " p " grün, " f " rot, " i " übersprungen"}'
grep -E "^test .* FAILED" target/linux-test.log
grep -E "^(skipping|skipped)|test skipped" target/linux-test.log | sort | uniq -c
exit $bad
