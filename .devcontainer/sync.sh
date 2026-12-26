#!/bin/bash
# Sync the read-only host clone (/src) into the build volume (/work).
#
# The repo itself is mirrored with --delete on every container start. The big
# submodules are NOT: they carry build state (TF-A build/, BaseTools objects,
# applied patchsets), so they are only re-copied when the commit pinned in the
# host clone differs from the one recorded in /work/.sync-stamps/.
#
#   sync.sh            normal sync
#   sync.sh --force    re-copy every submodule (drops their build state)
set -euo pipefail

SRC=/src
DST=/work
STAMPS="${DST}/.sync-stamps"
FORCE=false
[ "${1:-}" = "--force" ] && FORCE=true

SUBMODULES=(
    arm-trusted-firmware
    devicetree/mainline/upstream
    edk2
    edk2-non-osi
    edk2-platforms
    misc/rkbin
)

# /src is bind-mounted from the host and owned by another uid.
git config --global --add safe.directory '*'

mkdir -p "${DST}" "${STAMPS}"

# Paths that exist only on the volume (build output / generated files) or are
# handled per submodule below. Excluded paths are never deleted by --delete.
EXCLUDES=(
    --exclude=/workspace/
    --exclude=/RK3588_NOR_FLASH.img
    --exclude=/compile_commands.json
    --exclude=/.cache/
    --exclude=/.sync-stamps/
)
for sm in "${SUBMODULES[@]}"; do
    EXCLUDES+=(--exclude="/${sm}/")
done

rsync -a --delete "${EXCLUDES[@]}" "${SRC}/" "${DST}/"

for sm in "${SUBMODULES[@]}"; do
    stamp="${STAMPS}/${sm//\//_}"
    want="$(git -C "${SRC}/${sm}" rev-parse HEAD 2>/dev/null || echo unknown)"
    have="$(cat "${stamp}" 2>/dev/null || echo none)"

    if ! $FORCE && [ -d "${DST}/${sm}" ] && [ "${want}" = "${have}" ]; then
        echo "sync: ${sm} up to date (${want:0:10}), keeping build state"
        continue
    fi

    echo "sync: ${sm} ${have:0:10} -> ${want:0:10}"
    mkdir -p "${DST}/${sm}"
    rsync -a --delete "${SRC}/${sm}/" "${DST}/${sm}/"
    echo "${want}" > "${stamp}"
done
