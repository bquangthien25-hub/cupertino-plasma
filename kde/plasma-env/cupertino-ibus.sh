# Cupertino Plasma — chỉ phiên KDE Plasma đọc file này (~/.config/plasma-workspace/env/).
# App Wayland (Qt, GTK, Chrome, VS Code) gõ qua KWin/text-input nên không cần biến nào;
# hai biến dưới đây chỉ cho app chạy XWayland (vd. kitty với linux_display_server x11).
export XMODIFIERS=@im=ibus
export GLFW_IM_MODULE=ibus
