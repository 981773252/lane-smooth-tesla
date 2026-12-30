#!/bin/sh
# Keep lane-smooth bind mounts active only while the factory model is selected.
# When the model manager has a custom model active, yield (unmount lane-smooth
# layers) so the custom model pack is not hidden. Exits when disabled.
P=/home/thirdparty/lane-smooth
LOG=$P/keepalive.log
RUN=/run/thirdparty/lane-smooth
LIB_T=/usr/tesla/UI/lib/libApVizGodot.so.1.0.0
ZIP_T=/usr/tesla/UI/assets/ap_visualization.zip
STATE=/home/thirdparty/apviz-models/data/state/state.json
LIB_SRC=/thirdparty/lane-smooth/libApVizGodot.so
ZIP_SRC=/thirdparty/lane-smooth/ap_visualization.zip
mkdir -p "$RUN" 2>/dev/null || true
echo $$ > "$RUN/keepalive.pid" 2>/dev/null || true
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG"; }
top_root() {
    awk -v t="$1" '$5==t {r=$4} END{print r}' /proc/self/mountinfo
}
custom_model_active() {
    active=$(sed -n 's/.*"active":"\([^"]*\)".*/\1/p' "$STATE" 2>/dev/null)
    [ -n "$active" ] && return 0
    awk -v t="$ZIP_T" '$5==t && $4 ~ /\/apviz-models\/data\/packs\// {f=1} END{exit !f}' /proc/self/mountinfo
}
while :; do
    [ -f "$P/disabled" ] && exit 0
    changed=0
    if custom_model_active; then
        if [ "$(top_root "$ZIP_T")" = "$ZIP_SRC" ]; then
            umount "$ZIP_T" 2>/dev/null || umount -l "$ZIP_T" 2>/dev/null || true
            changed=1
        fi
        if [ "$(top_root "$LIB_T")" = "$LIB_SRC" ]; then
            umount "$LIB_T" 2>/dev/null || umount -l "$LIB_T" 2>/dev/null || true
            changed=1
        fi
    else
        if [ "$(top_root "$LIB_T")" != "$LIB_SRC" ]; then
            if mount --bind "$P/libApVizGodot.so" "$LIB_T" 2>/dev/null; then
                mount -o remount,bind,exec,nosuid,nodev "$LIB_T" 2>/dev/null || true
                changed=1
            fi
        fi
        if [ "$(top_root "$ZIP_T")" != "$ZIP_SRC" ]; then
            if mount --bind "$P/ap_visualization.zip" "$ZIP_T" 2>/dev/null; then
                changed=1
            fi
        fi
    fi
    if [ "$changed" = 1 ]; then
        if custom_model_active; then cm=1; else cm=0; fi
        log "sync custom=$cm lib=$(top_root "$LIB_T") zip=$(top_root "$ZIP_T")"
    fi
    sleep 3
done
