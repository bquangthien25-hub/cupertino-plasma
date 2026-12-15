#!/usr/bin/env bash
# Cài đặt hệ thống của app Cài đặt (Quickshell) → ~/.config/cupertino-plasma/system.conf
# rồi áp dụng ngay vào Hyprland (hypr/conf/user.lua: cupertino_user_apply). Không cần GNOME/KDE.
#
#   system-settings.sh set KEY VALUE     ghi một khoá (chỉ khoá trong danh sách, giá trị hợp lệ)
#   system-settings.sh unset KEY         xoá (về mặc định)
#   system-settings.sh get KEY           in giá trị đang lưu
#   system-settings.sh apply             áp dụng lại toàn bộ
#   system-settings.sh record on|off     tạm tắt / bật lại mọi phím tắt Hyprland (để ghi phím tắt mới)
set -euo pipefail

CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/cupertino-plasma"
CONF="$CONF_DIR/system.conf"

die() { echo "system-settings: $*" >&2; exit 2; }

is_bool()  { [[ $1 == 0 || $1 == 1 ]]; }
is_int()   { [[ $1 =~ ^[0-9]{1,5}$ ]] && (( 10#$1 >= $2 && 10#$1 <= $3 )); }
is_num()   { [[ $1 =~ ^-?[0-9]{1,2}(\.[0-9]{1,6})?$ ]] && awk -v v="$1" -v lo="$2" -v hi="$3" 'BEGIN { exit !(v >= lo && v <= hi) }'; }
is_combo() { [[ $1 =~ ^((SUPER|CTRL|SHIFT|ALT)\ \+\ ){1,3}[A-Za-z0-9_]{1,16}$ ]]; }

GESTURE_ACTIONS="none spaces hidden_windows mission_control launchpad spotlight notifications control_center prev_space next_space close_window minimize zoom fullscreen terminal screenshot lock back forward"
SHORTCUTS="spotlight launchpad mission_control terminal clipboard emoji screenshot_full screenshot_region screenshot_annotate screen_record lock force_quit"

valid() {   # valid KEY VALUE
    local k=$1 v=$2
    case $k in
        input.natural_scroll|touchpad.natural_scroll|touchpad.tap_to_click|touchpad.disable_while_typing|touchpad.clickfinger_behavior)
            is_bool "$v" ;;
        input.sensitivity)        is_num "$v" -1 1 ;;
        input.accel_profile)      [[ $v == adaptive || $v == flat ]] ;;
        input.repeat_rate)        is_int "$v" 10 80 ;;
        input.repeat_delay)       is_int "$v" 150 1000 ;;
        touchpad.scroll_factor)   is_num "$v" 0.2 2 ;;
        night.temperature)        is_int "$v" 2500 6500 ;;
        night.enabled)            is_bool "$v" ;;
        fx.cube)                  is_bool "$v" ;;
        power.battery_saver)      is_bool "$v" ;;
        switcher.style)           [[ $v == coverflow || $v == icons ]] ;;
        idle.dim|idle.lock|idle.display|idle.sleep)
            is_int "$v" 0 14400 ;;   # giây, 0 = không bao giờ
        monitor.*.mode)
            [[ ${k:8:-5} =~ ^[A-Za-z0-9_-]{1,32}$ ]] &&
            [[ $v == preferred || $v == highrr || $v == highres || $v =~ ^[0-9]{3,5}x[0-9]{3,5}@[0-9]{2,3}(\.[0-9]{1,3})?$ ]] ;;
        monitor.*.scale)
            [[ ${k:8:-6} =~ ^[A-Za-z0-9_-]{1,32}$ ]] && { [[ $v == auto ]] || is_num "$v" 0.5 3; } ;;
        shortcut.*)
            [[ " $SHORTCUTS " == *" ${k#shortcut.} "* ]] && { [[ $v == none ]] || is_combo "$v"; } ;;
        hotcorner.*)
            [[ ${k#hotcorner.} =~ ^(tl|tr|bl|br)$ ]] &&
            [[ " none mission_control hidden_windows desktop notifications control_center launchpad spotlight lock " == *" $v "* ]] ;;
        gesture.*)
            [[ ${k#gesture.} =~ ^[34]\.(left|right|up|down|pinchin|pinchout)$ ]] && [[ " $GESTURE_ACTIONS " == *" $v "* ]] ;;
        *) return 1 ;;
    esac
}

apply() {   # apply [KEY] — cử chỉ chỉ đăng ký được lúc đọc cấu hình → nạp lại Hyprland
    command -v hyprctl >/dev/null 2>&1 || return 0
    [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] || return 0
    if [[ ${1:-} == idle.* ]]; then "$(dirname "$(readlink -f "$0")")/idle-config.sh" restart || true
    elif [[ ${1:-} == gesture.* || ${1:-} == fx.cube ]]; then hyprctl reload >/dev/null 2>&1 || true
    else hyprctl eval 'cupertino_user_apply()' >/dev/null 2>&1 || true; fi
}

write_kv() {   # write_kv KEY [VALUE] — không có VALUE = xoá
    mkdir -p "$CONF_DIR"
    # nhiều lần ghi cùng lúc (kéo thanh trượt) không được làm mất khoá của nhau
    exec 9>"$CONF_DIR/.system.conf.lock"
    flock 9
    local tmp
    tmp=$(mktemp "$CONF_DIR/.system.conf.XXXXXX")
    if [[ -f $CONF ]]; then
        awk -v k="$1" -F= '$1 != k' "$CONF" > "$tmp"
    fi
    [[ $# -ge 2 ]] && printf '%s=%s\n' "$1" "$2" >> "$tmp"
    mv -f "$tmp" "$CONF"
}

cmd=${1:-}
case $cmd in
    set)
        [[ $# -eq 3 ]] || die "dùng: set KEY VALUE"
        valid "$2" "$3" || die "khoá hoặc giá trị không hợp lệ: $2=$3"
        write_kv "$2" "$3"; apply "$2" ;;
    unset)
        [[ $# -eq 2 ]] || die "dùng: unset KEY"
        [[ $2 =~ ^[a-z_]+(\.[A-Za-z0-9_-]+){1,2}$ ]] || die "khoá không hợp lệ: $2"
        write_kv "$2"; apply "$2" ;;
    get)
        [[ $# -eq 2 ]] || die "dùng: get KEY"
        [[ -f $CONF ]] && awk -v k="$2" -F= '$1 == k { sub(/^[^=]*=/, ""); print; exit }' "$CONF" ;;
    apply) apply ;;
    record)
        case ${2:-} in
            on)  hyprctl eval 'cupertino_record(true)' >/dev/null ;;
            off) hyprctl eval 'cupertino_record(false)' >/dev/null ;;
            *) die "dùng: record on|off" ;;
        esac ;;
    *) die "dùng: set | unset | get | apply | record" ;;
esac
