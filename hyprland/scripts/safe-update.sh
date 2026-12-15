#!/usr/bin/env bash
# cupertino-update — cập nhật Fedora mà không làm hỏng bản Hyprland đang chạy ngon.
#
#   cupertino-update setup       (một lần) khóa phiên bản bộ Hyprland + Quickshell, bật chụp
#                                snapshot Btrfs tự động trước/sau mỗi lần dnf cài/gỡ (snapper)
#   cupertino-update             cập nhật mọi thứ KHÁC (bộ Hyprland đứng yên), rồi kiểm tra
#   cupertino-update hyprland    chủ động nâng bộ Hyprland + Quickshell: snapshot → nâng →
#                                kiểm tra cấu hình → build lại plugin; lỗi thì tự quay về bản cũ
#   cupertino-update rollback    trả các gói hệ thống về trước lần dnf gần nhất (snapper)
#   cupertino-update status      xem gói nào đang khóa, snapshot gần đây
#
# Cấu hình của bạn (~/.config/hypr…) nằm trong git repo nên không bị update đụng tới.
set -euo pipefail

DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
# shellcheck source=lib-dnf.sh
source "$DIR/lib-dnf.sh"
HYPR_CONF="$HOME/.config/hypr/hyprland.lua"
# Bộ "dính chùm": nâng lẻ một gói là dễ lệch ABI / đổi API cấu hình
STACK=(hyprland hyprland-devel hyprland-plugins hyprland-plugin-hyprbars hyprland-uwsm hyprland-guiutils
       hyprland-qt-support aquamarine hyprutils hyprlang hyprgraphics hyprcursor hyprwire hyprtoolkit
       hyprlock hypridle hyprpaper hyprpicker hyprpolkitagent xdg-desktop-portal-hyprland quickshell)
ACTIONS=/etc/dnf/libdnf5-plugins/actions.d/cupertino-snapper.actions

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m✓\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m✗\033[0m %s\n' "$*" >&2; exit 1; }

installed_stack() { local p; for p in "${STACK[@]}"; do rpm -q "$p" >/dev/null 2>&1 && echo "$p"; done; }
have_snapper()    { command -v snapper >/dev/null && sudo snapper -c root list >/dev/null 2>&1; }

verify_config() {
    local out
    out=$(timeout 30 env -u HYPRLAND_INSTANCE_SIGNATURE Hyprland --verify-config -c "$HYPR_CONF" 2>&1 || true)
    if grep -q "config ok" <<<"$out"; then ok "Cấu hình Hyprland hợp lệ"; return 0; fi
    warn "Cấu hình Hyprland báo lỗi:"; grep -v "^\s*$" <<<"$out" | tail -15 >&2; return 1
}

# plugin tự build phải khớp đúng bản Hyprland đang cài
plugins_stale() {
    local stamp="$HOME/.local/lib/hyprland/.built-for"
    [[ "$(cat "$stamp" 2>/dev/null)" != "$(rpm -q hyprland)" ]]
}
rebuild_plugins() {
    log "Build lại plugin thanh tiêu đề cho $(rpm -q hyprland)"
    "$DIR/build-hyprbars.sh"
    mkdir -p "$HOME/.local/lib/hyprland"
    rpm -q hyprland > "$HOME/.local/lib/hyprland/.built-for"
    ok "Plugin đã build lại"
}

cmd_setup() {
    findmnt -no FSTYPE / | grep -q btrfs || warn "/ không phải Btrfs: bỏ qua snapshot, chỉ khóa phiên bản"
    log "Cài snapper + plugin hành động của dnf (cần mật khẩu sudo)"
    sudo dnf install -y snapper libdnf5-plugin-actions
    if findmnt -no FSTYPE / | grep -q btrfs; then
        if ! sudo snapper -c root list >/dev/null 2>&1; then
            sudo snapper -c root create-config /
        fi
        # giữ 10 cặp snapshot gần nhất, không chụp theo giờ (đỡ tốn ổ)
        sudo snapper -c root set-config NUMBER_LIMIT=10 NUMBER_LIMIT_IMPORTANT=5 TIMELINE_CREATE=no
        sudo install -d /etc/dnf/libdnf5-plugins/actions.d
        sudo tee "$ACTIONS" >/dev/null <<'EOF'
# MacLand: snapshot Btrfs trước/sau mỗi giao dịch dnf (cupertino-update rollback để quay lại)
pre_transaction::::/usr/bin/sh -c echo\ "tmp.cupertino_cmd=$(ps\ -o\ command\ --no-headers\ -p\ '${pid}')"
pre_transaction::::/usr/bin/sh -c echo\ "tmp.cupertino_pre=$(snapper\ -c\ root\ create\ -t\ pre\ -c\ number\ -p\ -d\ '${tmp.cupertino_cmd}')"
post_transaction::::/usr/bin/sh -c [\ -n\ "${tmp.cupertino_pre}"\ ]\ &&\ snapper\ -c\ root\ create\ -t\ post\ -c\ number\ --pre-number\ "${tmp.cupertino_pre}"\ -d\ "${tmp.cupertino_cmd}"\ ;\ echo\ tmp.cupertino_pre\ ;\ echo\ tmp.cupertino_cmd
EOF
        ok "Snapshot tự động trước/sau mỗi lần dnf đã bật"
    fi
    lock_stack
    # Quick Look xem tài liệu Office bằng ONLYOFFICE (xem scripts/office-preview.sh)
    if flatpak info org.onlyoffice.desktopeditors >/dev/null 2>&1 && ! rpm -q libreoffice-core >/dev/null 2>&1 \
       && { [[ ! -e /usr/bin/libreoffice ]] || grep -qE "Cupertino Plasma|MacLand" /usr/bin/libreoffice; }; then
        sudo install -m755 "$DIR/office-preview.sh" /usr/bin/libreoffice
        ok "Quick Look xem được .docx/.xlsx/.pptx (bằng ONLYOFFICE)"
    fi
    plugins_stale && rpm -q hyprland > "$HOME/.local/lib/hyprland/.built-for" 2>/dev/null || true
    ok "Xong. Từ giờ dùng: cupertino-update"
}

lock_stack() {
    local pkgs; mapfile -t pkgs < <(installed_stack)
    [[ ${#pkgs[@]} -gt 0 ]] || return 0
    sudo dnf versionlock delete "${pkgs[@]}" >/dev/null 2>&1 || true
    sudo dnf versionlock add "${pkgs[@]}" >/dev/null
    ok "Đã khóa phiên bản: ${pkgs[*]}"
}
unlock_stack() {
    local pkgs; mapfile -t pkgs < <(installed_stack)
    sudo dnf versionlock delete "${pkgs[@]}" >/dev/null 2>&1 || true
}

cmd_update() {
    sudo dnf versionlock list 2>/dev/null | grep -q '^hyprland-0:' \
        || warn "Bộ Hyprland CHƯA được khóa — chạy 'cupertino-update setup' trước cho an toàn"
    log "Cập nhật hệ thống (bộ Hyprland + Quickshell giữ nguyên)"
    # --skip-broken: một gói Fedora chưa build lại không chặn cả lần cập nhật
    sudo dnf upgrade --refresh -y --skip-broken
    dnf_retry_pending
    verify_config || warn "Cấu hình lỗi sau update — 'cupertino-update rollback' để quay lại"
    plugins_stale && rebuild_plugins
    ok "Cập nhật xong. Khởi động lại máy nếu có kernel mới."
}

cmd_hyprland() {
    local before; before=$(rpm -q hyprland quickshell | tr '\n' ' ')
    log "Đang dùng: $before"
    unlock_stack
    trap 'lock_stack' EXIT                       # dù thành công hay lỗi cũng khóa lại
    local pkgs; mapfile -t pkgs < <(installed_stack)
    sudo dnf upgrade --refresh -y "${pkgs[@]}"
    local after; after=$(rpm -q hyprland quickshell | tr '\n' ' ')
    [[ "$before" == "$after" ]] && { ok "Đã là bản mới nhất"; return 0; }
    log "Đã nâng: $after"
    if ! verify_config; then
        warn "Bản Hyprland mới không đọc được cấu hình hiện tại → quay về bản cũ"
        if sudo dnf history undo last -y; then ok "Đã quay về: $(rpm -q hyprland)"
        else warn "dnf không tải được bản cũ — dùng: cupertino-update rollback"; fi
        return 1
    fi
    rebuild_plugins
    ok "Xong. Đăng xuất rồi đăng nhập lại để dùng bản mới."
}

cmd_rollback() {
    have_snapper || die "Chưa bật snapshot (cupertino-update setup). Thử: sudo dnf history undo last"
    local line pre post
    line=$(sudo snapper -c root list --columns number,type,pre-number,date,description 2>/dev/null \
           | awk -F'|' '$2 ~ /post/ {l=$0} END {print l}')
    [[ -n "$line" ]] || die "Không có cặp snapshot nào"
    post=$(awk -F'|' '{gsub(/ /,"",$1); print $1}' <<<"$line")
    pre=$(awk -F'|' '{gsub(/ /,"",$3); print $3}' <<<"$line")
    echo "Lần dnf gần nhất: $(awk -F'|' '{print $4 "—" $5}' <<<"$line")"
    read -rp "Trả gói hệ thống về trạng thái TRƯỚC lần đó? [y/N] " a
    [[ $a == [yY]* ]] || exit 0
    sudo snapper -c root undochange "$pre..$post"
    ok "Đã quay về. Khởi động lại máy."
}

cmd_status() {
    echo "Hyprland:  $(rpm -q hyprland)    Quickshell: $(rpm -q quickshell)"
    echo "Plugin build cho: $(cat "$HOME/.local/lib/hyprland/.built-for" 2>/dev/null || echo '?')"
    echo; echo "Gói đang khóa:"; sudo dnf versionlock list 2>/dev/null | sed 's/^/  /' || true
    if [[ -s $PENDING_FILE ]]; then echo; echo "Gói chờ cài lại (repo đang lỗi):"; sed 's/^/  /' "$PENDING_FILE"; fi
    if have_snapper; then echo; echo "Snapshot gần đây:"; sudo snapper -c root list | tail -6; fi
}

case "${1:-update}" in
    setup)    cmd_setup ;;
    update)   cmd_update ;;
    hyprland) cmd_hyprland ;;
    rollback) cmd_rollback ;;
    status)   cmd_status ;;
    *) sed -n '2,12p' "$0"; exit 1 ;;
esac
