#!/bin/sh
# 四件套体检：一次看清 CarLife 全屏 / 命令桥 V3 / 补位 V4 / 顶部下拉手势 的活状态
# 用法: sh status.sh      （root 或不 root 都行，只读，唯一写操作是往 /tmp 写一个 ping）

BASE=/data/lge/cfs
VH=/vw/hmi/Resources/skin1/viewhandler.jar
HOOK=/data/lge/wlan/hook.sh
HERE=$(cd "$(dirname "$0")" && pwd 2>/dev/null || echo .)
TOK="st-$$-$(date +%s 2>/dev/null || echo 0)"
BAD=0

say() { printf '%-22s %s\n' "$1" "$2"; }
ok()  { say "$1" "[正常] $2"; }
ng()  { say "$1" "[异常] $2"; BAD=$((BAD + 1)); }

echo "===== CarLife 四件套体检 $(date '+%F %T' 2>/dev/null) ====="
echo

# ---------- 0. HMI ----------
PID=$(ps -eo pid,args 2>/dev/null | grep '[d]e.vw.mib.MIBMain' | awk '{print $1}' | head -1)
if [ -n "$PID" ]; then ok "HMI 主进程" "pid=$PID"; else ng "HMI 主进程" "没找到 MIBMain"; fi

# ---------- 1. 全屏（viewhandler + V20 守护） ----------
if [ -f "$VH" ]; then
    SZ=$(wc -c < "$VH" | tr -d ' ')
    H=$(sha256sum "$VH" 2>/dev/null | awk '{print $1}')
    if [ "$H" = "4354a43f15982ed35bd401f9b951e60e243a5e1174bfd9be9d1d989f464c8a46" ]; then
        ok "全屏 viewhandler" "1560 版 $SZ B"
    else
        ng "全屏 viewhandler" "不是 1560 版 ($SZ B, sha=${H%??????????????????????????????????????????????????????????})"
    fi
else
    ng "全屏 viewhandler" "$VH 不存在"
fi

if [ -n "$PID" ] && [ -f "/var/run/cfs-daemon.$PID.flag" ]; then
    ok "V20 守护" "已 attach (pid=$PID)"
else
    ng "V20 守护" "没有 attach 标记"
fi
if [ -f "$BASE/agent20.log" ]; then
    ST=$(grep -o 'state=[a-z]*' "$BASE/agent20.log" 2>/dev/null | tail -1)
    TK=$(grep -o 'tick=[0-9]*' "$BASE/agent20.log" 2>/dev/null | tail -1)
    say "  V20 心跳" "$TK $ST"
fi

# ---------- 2. 命令桥 V3 ----------
if [ -w /tmp ]; then
    printf 'ping %s' "$TOK" > /tmp/cfs-bridge3.cmd 2>/dev/null
    sleep 1
    REP=$(cat /tmp/cfs-bridge3.done 2>/dev/null)
    case "$REP" in
        *"$TOK"*) ok "命令桥 V3" "回执 $REP" ;;
        *)        ng "命令桥 V3" "1s 内没回执（.done 里是: ${REP:-空}）" ;;
    esac
fi

# ---------- 3. 补位 V4 ----------
if [ -f /tmp/cfs-seat4.log ]; then
    if grep -q 'seat v4 start' /tmp/cfs-seat4.log 2>/dev/null; then
        ok "补位 V4" "$(grep 'seat v4 start' /tmp/cfs-seat4.log | tail -1)"
    else
        ng "补位 V4" "日志里没有 start 行"
    fi
    say "  V4 最近" "$(tail -1 /tmp/cfs-seat4.log 2>/dev/null)"
else
    ng "补位 V4" "/tmp/cfs-seat4.log 不存在"
fi

# ---------- 4. 顶部下拉手势 ----------
GP=$(cat /var/run/cfs-gesture.pid 2>/dev/null)
if [ -n "$GP" ] && [ -d "/proc/$GP" ]; then
    ok "手势守护" "pid=$GP 在跑"
else
    ng "手势守护" "pid 文件=${GP:-无}，进程不在"
fi
if [ -f "$BASE/gesture.conf" ]; then
    say "  手势参数" "$(grep -E '^(POLL|TOP_Y|MIN_DROP|MODE|IDLE_RESUME)=' "$BASE/gesture.conf" 2>/dev/null | sed 's/[[:space:]]*#.*//' | tr '\n' ' ')"
fi
if [ -f "$BASE/gesture.log" ]; then
    say "  最近触发" "$(grep -E 'TRIGGER|解除暂停' "$BASE/gesture.log" 2>/dev/null | tail -1)"
fi

# ---------- 5. 开机自启挂钩 ----------
N=$(grep -c 'cfs_boot.sh\|cfs-gesture.sh --boot' "$HOOK" 2>/dev/null)
if [ "${N:-0}" -ge 2 ]; then
    ok "开机自启" "hook.sh 里有 $N 行 cfs 挂载"
else
    ng "开机自启" "hook.sh 只找到 ${N:-0} 行，重启会掉"
fi

echo
if [ "$BAD" -eq 0 ]; then echo "结论：四项都在跑，开机自启完整。"; else echo "结论：$BAD 项异常，见上面 [异常]。"; fi
