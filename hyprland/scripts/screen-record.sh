#!/usr/bin/env bash
# Quay video màn hình kiểu macOS (wf-recorder).
#   screen-record.sh [toggle]   đang quay → dừng; chưa quay → chọn vùng rồi quay:
#                               bấm vào một màn hình = quay cả màn hình, kéo chuột = quay một vùng, Esc = huỷ
#   screen-record.sh stop       dừng (nút ■ trên Menu Bar gọi lệnh này)
#   screen-record.sh status     in "recording <giây bắt đầu>" hoặc "idle"
# Video lưu vào ~/Videos/Screen Recordings ("Screen Recording 2026-12-14 at 15.40.12.mp4").
# Không thu âm thanh; đặt CUPERTINO_RECORD_AUDIO=1 để thu âm thanh hệ thống (loa đang dùng).
# Trạng thái báo cho Menu Bar qua: quickshell ipc call recording set <0|1> <giây bắt đầu>
set -uo pipefail
. "$(dirname "$(readlink -f "$0")")/lib-lang.sh"

RUN="${XDG_RUNTIME_DIR:-/tmp}"
PIDF="$RUN/cupertino-recording.pid"     # dòng 1: pid wf-recorder · dòng 2: tệp video · dòng 3: giây bắt đầu

notify() { command -v notify-send >/dev/null && notify-send -a "Screen Recording" -i media-record "$@" 2>/dev/null; }
tell_shell() { quickshell ipc call recording set "$1" "${2:-0}" >/dev/null 2>&1 || true; }

recording_pid() {
  [[ -f $PIDF ]] || return 1
  local pid; pid=$(sed -n 1p "$PIDF")
  [[ -n $pid ]] && kill -0 "$pid" 2>/dev/null && [[ $(cat "/proc/$pid/comm" 2>/dev/null) == wf-recorder ]] \
    && { echo "$pid"; return 0; }
  rm -f "$PIDF"; return 1
}

stop() {
  local pid file
  pid=$(recording_pid) || { tell_shell 0; return 0; }
  file=$(sed -n 2p "$PIDF")
  kill -INT "$pid"                                   # wf-recorder ghi nốt rồi đóng tệp mp4
  for _ in $(seq 1 100); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  rm -f "$PIDF"
  tell_shell 0
  if [[ -s $file ]]; then
    (
      act=$(timeout 120 notify-send -a "Screen Recording" -i video-x-generic -A open="$(t "Open" "Mở")" -A folder="$(t "Show in Folder" "Hiện trong thư mục")" \
            "$(t "Screen recording saved" "Đã lưu bản quay màn hình")" "$(basename "$file")" 2>/dev/null) || true
      case $act in
        open) xdg-open "$file" ;;
        folder) gio open "$(dirname "$file")" ;;
      esac
    ) >/dev/null 2>&1 &
    disown
  else
    notify "$(t "Screen recording failed" "Quay màn hình lỗi")" "$(t "No video was recorded." "Không có video nào được ghi.")"
  fi
}

start() {
  command -v wf-recorder >/dev/null || { notify "$(t "wf-recorder is missing" "Thiếu wf-recorder")" "sudo dnf install wf-recorder"; exit 1; }
  # bấm vào một màn hình (-o) = cả màn hình; kéo = một vùng; Esc = huỷ
  local geom; geom=$(slurp -o -d -b '#00000055' -c '#ffffffcc' -w 1) || exit 0
  local vids; vids=$(xdg-user-dir VIDEOS 2>/dev/null); [[ -n $vids && $vids != "$HOME" ]] || vids="$HOME/Videos"
  local dir="$vids/Screen Recordings"; mkdir -p "$dir"
  local base="$dir/Screen Recording $(date '+%Y-%m-%d at %H.%M.%S')"
  local audio=()
  if [[ ${CUPERTINO_RECORD_AUDIO:-0} == 1 ]]; then
    local sink; sink=$(pactl get-default-sink 2>/dev/null)
    [[ -n $sink ]] && audio=(--audio="$sink.monitor")
  fi
  # Bộ mã hoá khác nhau theo máy: ffmpeg của Fedora (ffmpeg-free) không có libx264, VA-API cần driver
  # (Intel đời mới: intel-media-driver của RPM Fusion). Thử lần lượt, cái nào chạy được thì dùng:
  #   libx264 (ffmpeg RPM Fusion) → h264_vaapi (GPU, nhẹ CPU) → libopenh264 → VP9 (.webm, luôn có)
  local render; render=$(ls /dev/dri/renderD* 2>/dev/null | head -1)
  local cands=("mp4|-c libx264 -p preset=veryfast -p crf=23 -x yuv420p")
  [[ -n $render ]] && cands+=("mp4|-c h264_vaapi -d $render")
  cands+=("mp4|-c libopenh264 -p b=8M" "webm|-c libvpx-vp9 -p deadline=realtime -p cpu-used=8 -p b=6M")
  local c ext opts file pid now
  for c in "${cands[@]}"; do
    ext=${c%%|*}; read -ra opts <<<"${c#*|}"
    file="$base.$ext"
    wf-recorder -g "$geom" -f "$file" "${opts[@]}" "${audio[@]}" </dev/null >"$RUN/cupertino-recording.log" 2>&1 &
    pid=$!; now=$(date +%s)
    sleep 0.8
    if kill -0 "$pid" 2>/dev/null; then
      printf '%s\n%s\n%s\n' "$pid" "$file" "$now" > "$PIDF"
      tell_shell 1 "$now"
      return 0
    fi
    rm -f "$file"                                    # bộ mã hoá này không chạy được → thử cái sau
  done
  notify "$(t "Screen recording failed" "Quay màn hình lỗi")" "$(tail -3 "$RUN/cupertino-recording.log")"
  exit 1
}

case "${1:-toggle}" in
  toggle) if recording_pid >/dev/null; then stop; else start; fi ;;
  stop)   stop ;;
  status) if recording_pid >/dev/null; then echo "recording $(sed -n 3p "$PIDF")"; else echo idle; fi ;;
  *)      echo "dùng: $0 [toggle|stop|status]" >&2; exit 2 ;;
esac
