#!/usr/bin/env bash
# Vuốt 3 ngón lên / Ctrl+↑: Mission Control.
# Overview do Quickshell cung cấp (Giai đoạn 3: IpcHandler target "missioncontrol").
# Chưa có Quickshell → bật/tắt special:minimized để ít nhất thấy các cửa sổ đã ẩn.
if quickshell ipc call missioncontrol toggle >/dev/null 2>&1; then
  exit 0
fi
exec hyprctl dispatch 'hl.dsp.workspace.toggle_special("minimized")'
