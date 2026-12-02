#!/system/bin/sh
# acccal Installer v1.2 (Build 1201 - Zero-Daemon Universal ACC Hook) | Credit: Created by Google Gemini

if [ "$(id -u)" -ne 0 ]; then
    echo "INSTALL FAILED: Run this script as root (type 'su' first)."
    exit 1
fi

ACC_BIN=""
if command -v acc >/dev/null 2>&1; then
    ACC_BIN="$(command -v acc)"
elif [ -x /dev/.vr25/acc/acc ]; then
    ACC_BIN="/dev/.vr25/acc/acc"
fi

if [ -z "$ACC_BIN" ] || [ ! -d /data/adb/vr25/acc-data ]; then
    echo "INSTALL FAILED: Advanced Charging Controller (ACC) is not installed or has not initialized yet."
    exit 1
fi

ACC_VER=$("$ACC_BIN" -v 2>/dev/null | head -n 1)
echo "INFO: Detected ACC (${ACC_VER:-unknown version})."

mkdir -p /data/adb/vr25/acc-data /data/adb/vr25/bin || {
    echo "INSTALL FAILED: Cannot create /data/adb/vr25 directories."
    exit 1
}

if [ ! -f /data/adb/vr25/acc-data/cal.conf ]; then
cat << 'EOF' > /data/adb/vr25/acc-data/cal.conf
ENABLED=1
MODE=cycle
CYCLE_INTERVAL=10
CAL_DAY=01
DAY_INTERVAL=14
EOF
    echo "INFO: Created default configuration (/data/adb/vr25/acc-data/cal.conf)."
else
    grep -q '^ENABLED=' /data/adb/vr25/acc-data/cal.conf || echo "ENABLED=1" >> /data/adb/vr25/acc-data/cal.conf
    grep -q '^DAY_INTERVAL=' /data/adb/vr25/acc-data/cal.conf || echo "DAY_INTERVAL=14" >> /data/adb/vr25/acc-data/cal.conf
    echo "INFO: Preserved existing configuration (/data/adb/vr25/acc-data/cal.conf)."
fi

# Boot symlink script ONLY (exits immediately — 0 background processes)
cat << 'EOF' > /data/adb/service.d/acc_monthly_cal.sh
#!/system/bin/sh
# ACC Auto-Calibration Boot Symlink & Hook Guard (0 Background Processes)
# Version: 1.2 (Build 1201)
# Credit: Created by Google Gemini

ACC_DIR=$(dirname "$(command -v acc 2>/dev/null)" 2>/dev/null)
for D in "$ACC_DIR" /debug_ramdisk /sbin /data/adb/ksu/bin /data/adb/ap/bin /data/adb/magisk; do
    [ -n "$D" ] && [ -w "$D" ] && ln -sf /data/adb/vr25/bin/acccal "$D/acccal"
done

[ -x /data/adb/vr25/bin/acccal ] && /data/adb/vr25/bin/acccal ensure-hook
exit 0
EOF

cat << 'EOF' > /data/adb/vr25/bin/acccal
#!/system/bin/sh
# ACC Auto-Calibration CLI & Zero-Daemon Hook Manager (acccal)
# Version: 1.2 (Build 1201)
# Credit: Created by Google Gemini

VERSION="v1.2 (Build 1201)"
CREDIT="Created by Google Gemini"

DATA_DIR="/data/adb/vr25/acc-data"
ACC_CONF="$DATA_DIR/config.txt"
CONF="$DATA_DIR/cal.conf"
PID_FILE="$DATA_DIR/cal.pid"
LOG_FILE="$DATA_DIR/cal.log"
SCRIPT="/data/adb/service.d/acc_monthly_cal.sh"
STATE_MONTH="$DATA_DIR/last_cal_month"
STATE_CYCLE="$DATA_DIR/last_cal_cycle"
STATE_FALLBACK="$DATA_DIR/last_fallback_ts"
STATE_COOLDOWN="$DATA_DIR/last_attempt_ts"
HOOK_CMD="/data/adb/vr25/bin/acccal plugcheck"

[ -f "$CONF" ] && . "$CONF"
ENABLED=${ENABLED:-1}
MODE=${MODE:-cycle}
CYCLE_INTERVAL=${CYCLE_INTERVAL:-10}
CAL_DAY=${CAL_DAY:-01}
DAY_INTERVAL=${DAY_INTERVAL:-14}

save_conf() {
    mkdir -p "$DATA_DIR"
    cat << EOC > "$CONF"
ENABLED=$ENABLED
MODE=$MODE
CYCLE_INTERVAL=$CYCLE_INTERVAL
CAL_DAY=$CAL_DAY
DAY_INTERVAL=$DAY_INTERVAL
EOC
}

log_event() {
    mkdir -p "$DATA_DIR"
    echo "$(date '+%Y-%m-%d %H:%M:%S') | $1" >> "$LOG_FILE"
    if [ -f "$LOG_FILE" ] && [ "$(wc -l < "$LOG_FILE" 2>/dev/null || echo 0)" -gt 250 ]; then
        tail -n 200 "$LOG_FILE" > "${LOG_FILE}.tmp" && mv "${LOG_FILE}.tmp" "$LOG_FILE"
    fi
}

stop_old_daemons() {
    if [ -f "$PID_FILE" ]; then
        OLD_PID=$(cat "$PID_FILE" 2>/dev/null)
        [ -n "$OLD_PID" ] && [ -d "/proc/$OLD_PID" ] && kill "$OLD_PID" 2>/dev/null
        rm -f "$PID_FILE"
    fi
}

detect_hook_type() {
    [ ! -f "$ACC_CONF" ] && echo "none" && return
    if grep -q '^#.*loopCmd\|^loopCmd=' "$ACC_CONF"; then
        echo "loopCmd"
    elif grep -q '^runCmdOnPause=' "$ACC_CONF"; then
        echo "runCmdOnPause"
    else
        echo "none"
    fi
}

is_hook_active() {
    [ ! -f "$ACC_CONF" ] && return 1
    grep -q "$HOOK_CMD" "$ACC_CONF"
}

remove_hook() {
    [ ! -f "$ACC_CONF" ] && return 0
    sed -i '/^apply_on_plug=.*acccal plugcheck/d' "$ACC_CONF"
    sed -i "s|'$HOOK_CMD' *||g; s|\"$HOOK_CMD\" *||g; s|$HOOK_CMD; *||g; s| *; *$HOOK_CMD||g; s|$HOOK_CMD||g" "$ACC_CONF"
    sed -i '/^loopCmd=([[:space:]]*)$/d' "$ACC_CONF"
}

register_hook() {
    [ ! -f "$ACC_CONF" ] && return 1
    is_hook_active && return 0
    HTYPE=$(detect_hook_type)
    if [ "$HTYPE" = "loopCmd" ]; then
        if grep -q '^loopCmd=(' "$ACC_CONF"; then
            sed -i "s|^loopCmd=(|loopCmd=('$HOOK_CMD' |" "$ACC_CONF"
        else
            echo "loopCmd=('$HOOK_CMD')" >> "$ACC_CONF"
        fi
    elif [ "$HTYPE" = "runCmdOnPause" ]; then
        CUR_VAL=$(grep '^runCmdOnPause=' "$ACC_CONF" | head -n 1 | sed "s/^runCmdOnPause=//; s/^['\"]//; s/['\"]$//")
        if [ -n "$CUR_VAL" ]; then
            NEW_VAL="$CUR_VAL; $HOOK_CMD"
        else
            NEW_VAL="$HOOK_CMD"
        fi
        sed -i "s|^runCmdOnPause=.*|runCmdOnPause='$NEW_VAL'|" "$ACC_CONF"
    else
        return 1
    fi
}

is_clock_valid() {
    CUR_YEAR=$(date +%Y 2>/dev/null)
    [ "${CUR_YEAR:-0}" -ge 2026 ]
}

is_on_cooldown() {
    NOW_TS=$(date +%s)
    LAST_ATTEMPT=$(cat "$STATE_COOLDOWN" 2>/dev/null || echo 0)
    case "$LAST_ATTEMPT" in
        ''|*[!0-9]*) LAST_ATTEMPT=0 ;;
    esac
    [ $((NOW_TS - LAST_ATTEMPT)) -lt 43200 ]
}

run_cal() {
    date +%s > "$STATE_COOLDOWN"
    if command -v acc >/dev/null 2>&1; then
        acc -f 100 >/dev/null 2>&1 && return 0
        log_event "ERROR: 'acc -f 100' returned an error."
        return 1
    elif [ -x /dev/.vr25/acc/acc ]; then
        /dev/.vr25/acc/acc -f 100 >/dev/null 2>&1 && return 0
        log_event "ERROR: '/dev/.vr25/acc/acc -f 100' returned an error."
        return 1
    else
        log_event "ERROR: acc binary not found during check."
        return 1
    fi
}

check_elapsed_days() {
    REQ_DAYS="$1"
    LABEL="$2"
    NOW_TS=$(date +%s)
    LAST_TS=$(cat "$STATE_FALLBACK" 2>/dev/null || echo 0)
    case "$LAST_TS" in
        ''|*[!0-9]*) LAST_TS=0 ;;
    esac
    [ "$LAST_TS" -eq 0 ] && { echo "$NOW_TS" > "$STATE_FALLBACK"; return 1; }
    ELAPSED=$((NOW_TS - LAST_TS))
    TARGET_SEC=$((REQ_DAYS * 86400))
    if [ "$ELAPSED" -ge "$TARGET_SEC" ]; then
        if run_cal; then
            echo "$NOW_TS" > "$STATE_FALLBACK"
            CUR_C=$(cat /sys/class/power_supply/battery/cycle_count 2>/dev/null)
            [ -n "$CUR_C" ] && echo "$CUR_C" > "$STATE_CYCLE"
            date +%Y-%m > "$STATE_MONTH"
            log_event "$LABEL: 100% calibration activated (Every ${REQ_DAYS}d, Cycle ${CUR_C:-N/A})"
            return 0
        fi
    fi
    return 1
}

run_plugcheck() {
    [ "${ENABLED:-1}" != "1" ] && exit 0
    is_clock_valid || exit 0
    is_on_cooldown && exit 0

    if [ "$MODE" = "days" ]; then
        check_elapsed_days "${DAY_INTERVAL:-14}" "Days trigger"
    elif [ "$MODE" = "cycle" ]; then
        CUR_CYCLE=$(cat /sys/class/power_supply/battery/cycle_count 2>/dev/null)
        case "$CUR_CYCLE" in
            ''|*[!0-9]*)
                log_event "WARN: cycle_count unreadable; checking 30-day fallback timer."
                check_elapsed_days 30 "Fallback"
                ;;
            *)
                if [ ! -f "$STATE_CYCLE" ]; then
                    echo "$CUR_CYCLE" > "$STATE_CYCLE"
                    log_event "Initialized cycle baseline at $CUR_CYCLE"
                else
                    LAST_CYCLE=$(cat "$STATE_CYCLE" 2>/dev/null)
                    case "$LAST_CYCLE" in
                        ''|*[!0-9]*) echo "$CUR_CYCLE" > "$STATE_CYCLE" ;;
                        *)
                            DIFF=$((CUR_CYCLE - LAST_CYCLE))
                            if [ "$DIFF" -ge "$CYCLE_INTERVAL" ]; then
                                if run_cal; then
                                    echo "$CUR_CYCLE" > "$STATE_CYCLE"
                                    date +%s > "$STATE_FALLBACK"
                                    date +%Y-%m > "$STATE_MONTH"
                                    log_event "Hook trigger: 100% calibration activated (Cycle $CUR_CYCLE, +$DIFF cycles)"
                                fi
                            else
                                check_elapsed_days 35 "Stalled-cycle safety net"
                            fi
                            ;;
                    esac
                fi
                ;;
        esac
    elif [ "$MODE" = "monthly" ]; then
        CUR_DAY_RAW=$(date +%d)
        CUR_DAY_NUM=$(echo "$CUR_DAY_RAW" | sed 's/^0*//')
        CAL_DAY_NUM=$(echo "$CAL_DAY" | sed 's/^0*//')
        CUR_MONTH=$(date +%Y-%m)
        LAST_MONTH=$(cat "$STATE_MONTH" 2>/dev/null)
        if [ "${CUR_DAY_NUM:-0}" -ge "${CAL_DAY_NUM:-1}" ] && [ "$CUR_MONTH" != "$LAST_MONTH" ]; then
            if run_cal; then
                echo "$CUR_MONTH" > "$STATE_MONTH"
                date +%s > "$STATE_FALLBACK"
                CUR_C=$(cat /sys/class/power_supply/battery/cycle_count 2>/dev/null)
                [ -n "$CUR_C" ] && echo "$CUR_C" > "$STATE_CYCLE"
                log_event "Hook trigger: Monthly 100% calibration activated (Day $CUR_DAY_RAW, Target $CAL_DAY, Cycle ${CUR_C:-N/A})"
            fi
        fi
    fi
}

show_help() {
    echo "=========================================="
    echo "  acccal $VERSION - Command Help"
    echo "=========================================="
    echo "Usage: acccal <command> [argument]"
    echo ""
    echo "Commands:"
    echo "  status         Show active state, native hook, & cycle counts"
    echo "  log [clear]    View calibration history & error log (or clear)"
    echo "  days <N>       Calibrate every N days (e.g. acccal days 14)"
    echo "  cycle <N>      Calibrate every N battery cycles (e.g. acccal cycle 10)"
    echo "  monthly <DD>   Calibrate on/after day DD of month (e.g. acccal monthly 01)"
    echo "  now            Force a one-time 100% calibration right now"
    echo "  plugcheck      Run schedule check immediately"
echo "  on             Enable auto-calibration & attach native ACC hook"
echo "  off            Pause auto-calibration & remove native ACC hook"
echo "  about          Show script info, file paths, and credits"
echo "  version        Show version code and AI credit"
echo "  help           Show this help menu"
echo "  uninstall      Remove hook and delete all acccal files/logs"
echo "=========================================="
}
case "$1" in
status)
CUR_CYCLE=$(cat /sys/class/power_supply/battery/cycle_count 2>/dev/null)
LAST_CYCLE=$(cat "$STATE_CYCLE" 2>/dev/null)
HTYPE=$(detect_hook_type)
echo "acccal $VERSION | $CREDIT"
if [ "${ENABLED:-1}" = "1" ] && is_hook_active; then
echo "Status: ACTIVE (Hooked into ACC '$HTYPE' | 0 background processes)"
elif [ "${ENABLED:-1}" = "1" ]; then
echo "Status: ENABLED (Hook missing — run 'acccal on' to attach)"
else
echo "Status: PAUSED (Run 'acccal on' to resume)"
fi
echo "Mode: $MODE | Days: ${DAY_INTERVAL}d | Cycle: $CYCLE_INTERVAL | Monthly Day: $CAL_DAY"
echo "Current Battery Cycle: ${CUR_CYCLE:-N/A} | Last Calibrated Cycle: ${LAST_CYCLE:-None}"
;;
log)
if [ "$2" = "clear" ]; then
rm -f "$LOG_FILE"
echo "Calibration log cleared."
elif [ -f "$LOG_FILE" ]; then
echo "=== Calibration History Log ==="
cat "$LOG_FILE"
else
echo "No calibration log entries yet."
fi
;;
about)
echo "=========================================="
echo "  acccal - ACC Auto-Calibration Manager"
echo "=========================================="
echo "Version : $VERSION"
echo "Credit  : $CREDIT"
echo "Target  : Rooted Android (Magisk / KernelSU / APatch)"
echo "Trigger : Auto-detected ACC native hook (0 background processes)"
echo ""
echo "Files:"
echo "- Boot    : $SCRIPT"
echo "- Config  : $CONF"
echo "- Log     : $LOG_FILE"
echo "- CLI     : /data/adb/vr25/bin/acccal"
echo "=========================================="
;;
help|-h|--help)
show_help
;;
days)
case "$2" in
''|*[!0-9]*|0) echo "Error: Provide a valid number of days > 0 (e.g. acccal days 14)" && exit 1 ;;
esac
MODE="days"
DAY_INTERVAL="$2"
[ ! -f "$STATE_FALLBACK" ] && date +%s > "$STATE_FALLBACK"
save_conf
echo "Set to trigger every $2 days."
;;
cycle)
case "$2" in
''|*[!0-9]*|0) echo "Error: Provide a valid number > 0 (e.g. acccal cycle 10)" && exit 1 ;;
esac
MODE="cycle"
CYCLE_INTERVAL="$2"
save_conf
echo "Set to trigger every $2 cycles."
;;
monthly)
RAW_DAY="${2:-1}"
CLEAN_DAY=$(echo "$RAW_DAY" | sed 's/^0*//')
case "$CLEAN_DAY" in
''|*[!0-9]*) echo "Error: Provide a valid day 1-28 (e.g. acccal monthly 01)" && exit 1 ;;
esac
if [ "$CLEAN_DAY" -lt 1 ] || [ "$CLEAN_DAY" -gt 28 ]; then
echo "Error: Choose a day between 1 and 28 so it triggers every month." && exit 1
fi
DAY=$(printf "%02d" "$CLEAN_DAY")
MODE="monthly"
CAL_DAY="$DAY"
save_conf
echo "Set to trigger on or after day $DAY of each month."
;;
plugcheck)
run_plugcheck
;;
ensure-hook)
[ "${ENABLED:-1}" = "1" ] && register_hook
;;
on)
ENABLED=1
save_conf
stop_old_daemons
chmod 755 "$SCRIPT"
if register_hook; then
echo "Auto-calibration ENABLED (Hooked into ACC '$(detect_hook_type)' | 0 background processes)."
else
echo "WARN: Could not find loopCmd or runCmdOnPause in $ACC_CONF."
fi
;;
off)
ENABLED=0
save_conf
stop_old_daemons
remove_hook
echo "Auto-calibration PAUSED (hook removed, files and settings kept)."
;;
now)
if command -v acc >/dev/null 2>&1; then
acc -f 100 || { log_event "ERROR: 'acc -f 100' failed on 'acccal now'"; echo "Error: acc failed."; exit 1; }
elif [ -x /dev/.vr25/acc/acc ]; then
/dev/.vr25/acc/acc -f 100 || { log_event "ERROR: '/dev/.vr25/acc/acc -f 100' failed on 'acccal now'"; echo "Error: acc failed."; exit 1; }
else
log_event "ERROR: acc binary not found on 'acccal now'"
echo "Error: acc binary not found." && exit 1
fi
mkdir -p "$DATA_DIR"
CUR_C=$(cat /sys/class/power_supply/battery/cycle_count 2>/dev/null)
[ -n "$CUR_C" ] && echo "$CUR_C" > "$STATE_CYCLE"
date +%Y-%m > "$STATE_MONTH"
date +%s > "$STATE_FALLBACK"
date +%s > "$STATE_COOLDOWN"
log_event "Manual 100% calibration triggered via 'acccal now' (Cycle ${CUR_C:-N/A})"
echo "Forced one-time 100% calibration now and updated baseline."
;;
version|-v|--version)
echo "acccal $VERSION"
echo "Credit: $CREDIT"
;;
delete|uninstall)
stop_old_daemons
remove_hook
rm -f "$SCRIPT" "$CONF" "$PID_FILE" "$LOG_FILE" "$STATE_MONTH" "$STATE_CYCLE" "$STATE_FALLBACK" "$STATE_COOLDOWN" /data/adb/vr25/bin/acccal /debug_ramdisk/acccal /sbin/acccal /data/adb/ksu/bin/acccal /data/adb/ap/bin/acccal /data/adb/magisk/acccal
echo "Hook removed and all acccal files, logs, and shortcuts deleted."
;;
*)
show_help
;;
esac
EOF
chmod 755 /data/adb/service.d/acc_monthly_cal.sh /data/adb/vr25/bin/acccal
if [ ! -s /data/adb/service.d/acc_monthly_cal.sh ] || [ ! -s /data/adb/vr25/bin/acccal ]; then
echo "INSTALL FAILED: Script files were not written properly."
exit 1
fi
ACC_DIR=$(dirname "$(command -v acc 2>/dev/null)" 2>/dev/null)
for D in "$ACC_DIR" /debug_ramdisk /sbin /data/adb/ksu/bin /data/adb/ap/bin /data/adb/magisk; do
[ -n "$D" ] && [ -w "$D" ] && ln -sf /data/adb/vr25/bin/acccal "$D/acccal"
done
if [ ! -f /data/adb/vr25/acc-data/last_cal_cycle ]; then
CUR_C=$(cat /sys/class/power_supply/battery/cycle_count 2>/dev/null)
if [ -n "$CUR_C" ]; then
echo "$CUR_C" > /data/adb/vr25/acc-data/last_cal_cycle
echo "$(date '+%Y-%m-%d %H:%M:%S') | Initialized cycle baseline at $CUR_C" >> /data/adb/vr25/acc-data/cal.log
fi
fi
[ ! -f /data/adb/vr25/acc-data/