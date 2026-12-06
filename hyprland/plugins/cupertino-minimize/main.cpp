// cupertino-minimize — bật nút thu nhỏ (🟡) cho app GTK4 / libadwaita trong Hyprland.
//
// Vì sao cần: GTK chỉ bật hành động "window.minimize" khi compositor báo khả năng
// MINIMIZE qua sự kiện xdg_toplevel.wm_capabilities (gtk/gtkwindow.c, hàm cập nhật
// action: `capabilities & GDK_TOPLEVEL_CAPABILITIES_MINIMIZE`). Hyprland 0.57 chỉ báo
// FULLSCREEN + MAXIMIZE (src/protocols/XDGShell.cpp), nên nút vàng của mọi app GTK4
// bị tắt (theme vẽ trong suốt → khoảng trống giữa nút đỏ và xanh).
//
// Cách làm: khi một cửa sổ Wayland mở, gửi lại wm_capabilities có thêm MINIMIZE và
// WINDOW_MENU, rồi xếp một configure (wm_capabilities được áp dụng ở configure kế tiếp).
// Khi người dùng bấm 🟡, app gửi set_minimized → Hyprland phát sự kiện "window.minimize"
// → hypr/conf/rules.lua chuyển cửa sổ xuống Dock (special:minimized).
//
// Ngoài ra: gắn tag "cupertino_csd" cho cửa sổ tự vẽ thanh tiêu đề (xem wantsServerSide).
//
// Build: hyprland/scripts/build-hyprbars.sh (dùng chung cây header khớp phiên bản).

#include <any>
#include <cstdio>
#include <cstdlib>
#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/event/EventBus.hpp>
// m_resource / m_toplevels là private; plugin chỉ đọc danh sách và gửi sự kiện.
// Mọi header khác đã include ở trên, nên chỉ XDGShell.hpp bị "mở khoá".
#define private public
#include <hyprland/src/protocols/XDGShell.hpp>
#include <hyprland/src/protocols/XDGDecoration.hpp>
#include <hyprland/src/protocols/ServerDecorationKDE.hpp>
#undef private

inline HANDLE PHANDLE = nullptr;

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

static void advertise(CXDGToplevelResource* tl) {
    if (!tl || !tl->m_resource)
        return;
    // wm_capabilities chỉ có từ xdg_toplevel v5. Gửi cho client bind bản cũ hơn (Qt5: v1–4)
    // làm client chết ngay ("interface 'xdg_toplevel' has no event 3").
    if (wl_resource_get_version(tl->m_resource->resource()) < 5)
        return;

    wl_array arr;
    wl_array_init(&arr);
    for (uint32_t cap : {XDG_TOPLEVEL_WM_CAPABILITIES_WINDOW_MENU, XDG_TOPLEVEL_WM_CAPABILITIES_MAXIMIZE,
                         XDG_TOPLEVEL_WM_CAPABILITIES_FULLSCREEN, XDG_TOPLEVEL_WM_CAPABILITIES_MINIMIZE}) {
        auto p = static_cast<uint32_t*>(wl_array_add(&arr, sizeof(uint32_t)));
        *p     = cap;
    }
    tl->m_resource->sendWmCapabilities(&arr);
    wl_array_release(&arr);

    if (auto owner = tl->m_owner.lock())
        owner->scheduleConfigure();
}

// App có tự vẽ thanh tiêu đề (CSD) không? Cửa sổ Wayland nào xin compositor vẽ viền
// (xdg-decoration hoặc giao thức KDE, chế độ server-side: kitty, app Qt, VS Code với
// titleBarStyle native…) thì cần thanh hyprbars; còn lại (GTK3/4, libadwaita, Firefox,
// Chrome, Electron khung tự vẽ…) đã có nút riêng → gắn tag "cupertino_csd", và
// hypr/conf/plugins.lua tắt hyprbars cho tag này. Nhờ vậy không cần danh sách app.
static bool wantsServerSide(CXDGToplevelResource* tl) {
    if (PROTO::xdgDecoration) {
        auto it = PROTO::xdgDecoration->m_decorations.find(tl->m_resource->resource());
        if (it != PROTO::xdgDecoration->m_decorations.end() && it->second)
            return it->second->mostRecentlySent == ZXDG_TOPLEVEL_DECORATION_V1_MODE_SERVER_SIDE;
    }
    if (PROTO::serverDecorationKDE) {
        auto owner = tl->m_owner.lock();
        auto surf  = owner ? owner->m_surface.lock() : nullptr;
        for (auto& d : PROTO::serverDecorationKDE->m_decos)
            if (d && surf && d->m_surf == surf)
                return d->m_mostRecentlySent == ORG_KDE_KWIN_SERVER_DECORATION_MODE_SERVER;
    }
    return false;
}

static void tagCSD(PHLWINDOW w) {
    char buf[160];
    snprintf(buf, sizeof buf, "hl.dsp.window.tag({ tag = \"+cupertino_csd\", window = \"address:0x%lx\" })", (unsigned long)(uintptr_t)w.get());
    HyprlandAPI::invokeHyprctlCommand("dispatch", buf);
}

static void onWindowOpen(PHLWINDOW w) {
    if (!PROTO::xdgShell)
        return;
    // window.open chỉ phát một lần cho mỗi cửa sổ → không cần đánh dấu đã gửi
    int n = 0, hit = 0;
    for (auto& tl : PROTO::xdgShell->m_toplevels) {
        n++;
        if (tl->m_window.lock() == w) {
            hit++;
            advertise(tl.get());
            if (tl->m_resource && !wantsServerSide(tl.get()))
                tagCSD(w);
        }
    }
    if (getenv("CUPERTINO_MINIMIZE_DEBUG"))
        fprintf(stderr, "[cupertino-minimize] open %p: %d toplevels, %d matched\n", (void*)w.get(), n, hit);
    (void)n;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    PHANDLE = handle;

    if (std::string{__hyprland_api_get_hash()} != std::string{__hyprland_api_get_client_hash()}) {
        HyprlandAPI::addNotification(PHANDLE, "[cupertino-minimize] Version mismatch — chạy lại scripts/build-hyprbars.sh",
                                     CHyprColor{1.0, 0.2, 0.2, 1.0}, 5000);
        throw std::runtime_error("[cupertino-minimize] Version mismatch");
    }

    static auto P = Event::bus()->m_events.window.open.listen([](PHLWINDOW w) { onWindowOpen(w); });

    // Cửa sổ đã mở trước khi nạp plugin
    if (PROTO::xdgShell)
        for (auto& tl : PROTO::xdgShell->m_toplevels) {
            advertise(tl.get());
            if (auto w = tl->m_window.lock(); w && tl->m_resource && !wantsServerSide(tl.get()))
                tagCSD(w);
        }

    return {"cupertino-minimize", "Yellow minimize button for GTK4 apps; tags client-decorated windows (cupertino_csd)", "Cupertino Plasma", "1.0"};
}

APICALL EXPORT void PLUGIN_EXIT() {}
