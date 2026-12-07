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
// Khi người dùng bấm 🟡, app gửi xdg_toplevel.set_minimized. Hyprland 0.57 NHẬN nhưng BỎ yêu
// cầu đó (XDGShell đặt requestsMinimize rồi phát stateChanged; CWindow::onUpdateState chỉ đọc
// fullscreen/maximized, CWaylandBackend::setMinimized rỗng) và không phát "window.minimize".
// Hậu quả: Chrome/Firefox/Electron/Qt tưởng mình đã thu nhỏ, ngừng vẽ → cửa sổ "đơ" tại chỗ.
// Vì vậy plugin nghe stateChanged của từng toplevel và tự phát window.minimize →
// hypr/conf/rules.lua → cupertino_minimize() (cùng đường với 🟡 hyprbars, Super+H/M/↓).
//
// Ngoài ra: gắn tag "cupertino_csd" cho cửa sổ tự vẽ thanh tiêu đề (xem wantsServerSide).
//
// Build: hyprland/scripts/build-hyprbars.sh (dùng chung cây header khớp phiên bản).

#include <any>
#include <algorithm>
#include <unordered_map>
#include <vector>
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
// 1 = server-side (cần hyprbars), 0 = client-side (app tự vẽ), -1 = chưa biết (chưa thương lượng)
static int decorationMode(CXDGToplevelResource* tl) {
    if (PROTO::xdgDecoration) {
        auto it = PROTO::xdgDecoration->m_decorations.find(tl->m_resource->resource());
        if (it != PROTO::xdgDecoration->m_decorations.end() && it->second && it->second->mostRecentlySent != 0)
            return it->second->mostRecentlySent == ZXDG_TOPLEVEL_DECORATION_V1_MODE_SERVER_SIDE ? 1 : 0;
    }
    if (PROTO::serverDecorationKDE) {
        auto owner = tl->m_owner.lock();
        auto surf  = owner ? owner->m_surface.lock() : nullptr;
        for (auto& d : PROTO::serverDecorationKDE->m_decos)
            if (d && surf && d->m_surf == surf && d->m_mostRecentlySent != 0)
                return d->m_mostRecentlySent == ORG_KDE_KWIN_SERVER_DECORATION_MODE_SERVER ? 1 : 0;
    }
    return -1;
}
static bool wantsServerSide(CXDGToplevelResource* tl) {
    return decorationMode(tl) == 1;
}

// toplevel → listener stateChanged (để phát window.minimize khi app xin thu nhỏ)
struct SMinHook {
    WP<CXDGToplevelResource> toplevel;
    CHyprSignalListener      listener;
};
static std::unordered_map<CXDGToplevelResource*, SMinHook> g_minHooks;

static void hookMinimize(SP<CXDGToplevelResource> tl) {
    std::erase_if(g_minHooks, [](const auto& kv) { return kv.second.toplevel.expired(); });
    if (!tl || g_minHooks.contains(tl.get()))
        return;
    WP<CXDGToplevelResource> weak = tl;
    g_minHooks[tl.get()]          = {weak, tl->m_events.stateChanged.listen([weak] {
        const auto TL = weak.lock();
        // requestsMinimize chỉ có giá trị trong lúc stateChanged đang phát (bị reset ngay sau)
        if (!TL || !TL->m_state.requestsMinimize.value_or(false))
            return;
        const auto W = TL->m_window.lock();
        if (!W)
            return;
        if (getenv("CUPERTINO_MINIMIZE_DEBUG"))
            fprintf(stderr, "[cupertino-minimize] set_minimized from %p\n", (void*)W.get());
        Event::bus()->m_events.window.minimize.emit(W, true);
    })};
}

static void dispatchTag(PHLWINDOW w, const char* tag) {
    char buf[160];
    snprintf(buf, sizeof buf, "hl.dsp.window.tag({ tag = \"%s\", window = \"address:0x%lx\" })", tag, (unsigned long)(uintptr_t)w.get());
    HyprlandAPI::invokeHyprctlCommand("dispatch", buf);
}

// Cửa sổ đã gắn cupertino_csd. Mỗi lần đọc lại config (hyprctl reload…) Hyprland XOÁ tag động →
// app tự vẽ nút (không có trong danh sách CSD_APPS) bị hyprbars vẽ thêm thanh = 2 bộ nút.
// Sau reload: gắn lại tag cho các cửa sổ này.
static std::vector<PHLWINDOWREF> g_csdWindows;

static void tagCSD(PHLWINDOW w) {
    std::erase_if(g_csdWindows, [](const auto& r) { return !r; });
    if (std::ranges::none_of(g_csdWindows, [&](const auto& r) { return r.lock() == w; }))
        g_csdWindows.emplace_back(w);
    dispatchTag(w, "+cupertino_csd");
}

static void onConfigReloaded() {
    std::erase_if(g_csdWindows, [](const auto& r) { return !r; });
    for (auto& r : g_csdWindows)
        if (auto w = r.lock())
            dispatchTag(w, "+cupertino_csd");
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
            hookMinimize(tl);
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
    static auto P2 = Event::bus()->m_events.config.reloaded.listen([] { onConfigReloaded(); });

    // Cửa sổ đã mở trước khi nạp plugin
    if (PROTO::xdgShell)
        for (auto& tl : PROTO::xdgShell->m_toplevels) {
            advertise(tl.get());
            hookMinimize(tl);
            // Nạp lại plugin giữa phiên (build-hyprbars.sh): chỉ gắn tag khi CHẮC app tự vẽ viền.
            // "Chưa biết" mà gắn tag thì hyprbars giấu thanh của app cần nó (VS Code native titlebar)
            // và không hiện lại kể cả khi tag mất sau reload (hyprbars chỉ xét lại khi rule đổi).
            if (auto w = tl->m_window.lock(); w && tl->m_resource && decorationMode(tl.get()) == 0)
                tagCSD(w);
        }

    return {"cupertino-minimize", "Yellow minimize button for every Wayland app (GTK4, Chrome, Firefox…); tags client-decorated windows (cupertino_csd)", "Cupertino Plasma", "1.0"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    g_minHooks.clear();
}
