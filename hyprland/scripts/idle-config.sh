#!/usr/bin/env bash
# Sinh cấu hình hypridle từ thời gian chờ chọn trong Cài đặt → Màn hình khoá.
#
#   idle-config.sh write     ghi ~/.config/cupertino-plasma/hypridle.conf
#   idle-config.sh restart   ghi rồi khởi động lại hypridle (dưới Hyprland) để áp dụng ngay
#
# Giá trị (giây, 0 = không bao giờ) ở ~/.config/cupertino-plasma/system.conf, ghi qua
# system-settings.sh set idle.dim|idle.lock|idle.display|idle.sleep N:
#   idle.dim      giảm sáng màn hình        (mặc định 180  = 3 phút)
#   idle.lock     khoá màn hình             (mặc định 300  = 5 phút)
#   idle.display  tắt màn hình              (mặc định 420  = 7 phút)
#   idle.sleep    ngủ, chỉ khi đang dùng pin (mặc định 900 = 15 phút)
# hypr/hypridle.conf trong repo giữ đúng các mặc định này (dùng khi chạy hypridle tay).
set -euo pipefail

CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/cupertino-plasma"
SYS="$CONF_DIR/system.conf"
OUT="$CONF_DIR/hypridle.conf"

get() {   # get KEY DEFAULT — chỉ nhận số nguyên hợp lệ
    local v=""
    [[ -f $SYS ]] && v=$(awk -v k="$1" -F= '$1 == k { sub(/^[^=]*=/, ""); print; exit }' "$SYS")
    [[ $v =~ ^[0-9]{1,5}$ ]] && echo $((10#$v)) || echo "$2"
}

write() {
    local dim lock display sleep
    dim=$(get idle.dim 180); lock=$(get idle.lock 300)
    display=$(get idle.display 420); sleep=$(get idle.sleep 900)
    mkdir -p "$CONF_DIR"
    local tmp; tmp=$(mktemp "$CONF_DIR/.hypridle.conf.XXXXXX")
    {
        cat <<'EOF'
# Sinh tự động bởi scripts/idle-config.sh từ Cài đặt → Màn hình khoá — đừng sửa tay.
general {
    lock_cmd = pidof hyprlock || hyprlock
    before_sleep_cmd = loginctl lock-session
    after_sleep_cmd = hyprctl dispatch 'hl.dsp.dpms({ action = "on" })'
    ignore_dbus_inhibit = false
    ignore_systemd_inhibit = false
}
EOF
        (( dim > 0 )) && cat <<EOF

listener {
    timeout = $dim
    on-timeout = brightnessctl -s set 10%
    on-resume = brightnessctl -r
}
EOF
        (( lock > 0 )) && cat <<EOF

listener {
    timeout = $lock
    on-timeout = loginctl lock-session
}
EOF
        (( display > 0 )) && cat <<EOF

listener {
    timeout = $display
    on-timeout = hyprctl dispatch 'hl.dsp.dpms({ action = "off" })'
    on-resume = hyprctl dispatch 'hl.dsp.dpms({ action = "on" })' && brightnessctl -r
}
EOF
        (( sleep > 0 )) && cat <<EOF

listener {
    timeout = $sleep
    on-timeout = sh -c 'for a in /sys/class/power_supply/A*/online; do [ "\$(cat "\$a")" = 1 ] && exit 0; done; systemctl suspend'
}
EOF
        true
    } > "$tmp"
    mv -f "$tmp" "$OUT"
}

case ${1:-} in
    write) write ;;
    restart)
        # nhiều lần đổi liền nhau (Khôi phục mặc định = 4 khoá) → lần lượt, không để 2 hypridle chạy song song
        mkdir -p "$CONF_DIR"; exec 9>"$CONF_DIR/.hypridle.lock"; flock 9
        write
        pkill -x hypridle || true
        for _ in $(seq 20); do pgrep -x hypridle >/dev/null || break; sleep 0.05; done
        # chạy lại dưới Hyprland (không làm con của app Cài đặt / shell gọi script này)
        if [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] && command -v hyprctl >/dev/null 2>&1; then
            hyprctl eval "hl.exec_cmd(\"hypridle -c $OUT\")" >/dev/null
        else
            setsid -f hypridle -c "$OUT" >/dev/null 2>&1 9>&-   # không để hypridle giữ khoá
        fi
        for _ in $(seq 40); do pgrep -x hypridle >/dev/null && break; sleep 0.05; done ;;
    *) echo "dùng: idle-config.sh write | restart" >&2; exit 2 ;;
esac
