#!/bin/sh
# Mount the lane-smooth patched renderer and shader/skin pack from /home.
# Idempotent; originals in /usr stay untouched.
set -eu
P=/home/thirdparty/lane-smooth
LIB_T=/usr/tesla/UI/lib/libApVizGodot.so.1.0.0
ZIP_T=/usr/tesla/UI/assets/ap_visualization.zip
LIB_SRC=$P/libApVizGodot.so
ZIP_SRC=$P/ap_visualization.zip
[ -f "$LIB_SRC" ] || { echo "missing $LIB_SRC" >&2; exit 1; }
[ -f "$ZIP_SRC" ] || { echo "missing $ZIP_SRC" >&2; exit 1; }

top_root() {
    awk -v t="$1" '$5==t {r=$4} END{print r}' /proc/self/mountinfo
}

if [ "$(top_root "$LIB_T")" != "/thirdparty/lane-smooth/libApVizGodot.so" ]; then
    mount --bind "$LIB_SRC" "$LIB_T"
fi
# /home is mounted noexec; the bind mount must allow library mappings.
mount -o remount,bind,exec,nosuid,nodev "$LIB_T"

# Wait briefly for the model manager's pack mount so ours stacks on top of it.
i=0
while [ -z "$(top_root "$ZIP_T")" ] && [ "$i" -lt 12 ]; do
    sleep 1
    i=$((i + 1))
done
if [ "$(top_root "$ZIP_T")" != "/thirdparty/lane-smooth/ap_visualization.zip" ]; then
    mount --bind "$ZIP_SRC" "$ZIP_T"
fi
echo LANE_SMOOTH_MOUNTS_READY
