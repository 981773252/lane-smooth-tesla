#!/bin/sh
# 回滚 lane-smooth（SR 显示增强）挂载：恢复原厂 libApVizGodot 与车辆模型包 zip。
set -u
P=/home/thirdparty/lane-smooth
LIB_T=/usr/tesla/UI/lib/libApVizGodot.so.1.0.0
ZIP_T=/usr/tesla/UI/assets/ap_visualization.zip
touch "$P/disabled" 2>/dev/null || true
if [ -f /run/thirdparty/lane-smooth/keepalive.pid ]; then
    kill -9 "$(cat /run/thirdparty/lane-smooth/keepalive.pid 2>/dev/null)" 2>/dev/null || true
fi
top_root() {
    awk -v t="$1" '$5==t {r=$4} END{print r}' /proc/self/mountinfo
}
for pair in "$LIB_T:/thirdparty/lane-smooth/libApVizGodot.so" \
            "$ZIP_T:/thirdparty/lane-smooth/ap_visualization.zip"; do
    t=${pair%%:*}
    want=${pair#*:}
    if [ "$(top_root "$t")" = "$want" ]; then
        umount "$t" 2>/dev/null || umount -l "$t" 2>/dev/null || true
    fi
done
# 让可视化进程重新加载原厂库与包
sv restart apviz >/dev/null 2>&1 || sv start apviz >/dev/null 2>&1 || true
echo "LANE_SMOOTH_ROLLBACK_DONE lib=$(top_root "$LIB_T") zip=$(top_root "$ZIP_T")"
