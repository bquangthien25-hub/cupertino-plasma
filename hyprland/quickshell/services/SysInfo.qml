pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Trạng thái hệ thống không có sẵn API trong Quickshell (GPU, VPN, tuned, conservation,
// độ sáng, Wi-Fi) — lấy từ scripts/qs-status.sh (5s/lần) + fcitx5 (1s/lần).
Singleton {
    id: root

    readonly property string scripts: Quickshell.env("HOME") + "/.local/share/cupertino-plasma/hyprland/scripts"

    property string gpu: "none"         // none | off | idle | on
    property string vpnIf: ""
    property string vpnIp: ""
    property string tuned: ""
    property int conservation: -1       // -1 = không hỗ trợ
    property int brightness: -1         // %
    property bool wifiOn: false
    property string ssid: ""
    property int wifiSignal: 0
    property bool ethernet: false
    property string ime: "E"            // "V" (Unikey/Bamboo) | "E"

    readonly property string powerMode: tuned === "powersave" || tuned === "balanced-battery" ? "low"
        : (tuned === "throughput-performance" || tuned === "latency-performance" || tuned === "accelerator-performance") ? "performance"
        : "balanced"

    function refresh() { if (!statusProc.running) statusProc.running = true }
    function refreshSoon() { soon.restart() }

    // ── Hành động ──
    // Bật/tắt Bluetooth. Khi đã bị rfkill chặn mềm (vd. tắt từ phiên khác / chế độ máy bay),
    // BlueZ không bật được nguồn: phải gỡ chặn trước rồi mới bật.
    function setBluetooth(adapter, on) {
        if (!on) { if (adapter) adapter.enabled = false; return; }
        Quickshell.execDetached(["sh", "-c", "rfkill unblock bluetooth; for i in 1 2 3 4 5; do bluetoothctl power on && exit; sleep 0.4; done"]);
    }
    function setPowerMode(mode) {
        const profile = mode === "low" ? "powersave" : mode === "performance" ? "throughput-performance" : "balanced";
        tuned = profile;
        Quickshell.execDetached(["tuned-adm", "profile", profile]);
        refreshSoon();
    }
    function toggleConservation() {
        conservation = conservation === 1 ? 0 : 1;
        Quickshell.execDetached([scripts + "/toggle-conservation.sh", "toggle"]);
        refreshSoon();
    }
    function setBrightness(pct) {
        brightness = Math.max(1, Math.round(pct));
        brightnessHold.restart();
        Quickshell.execDetached(["brightnessctl", "-q", "set", brightness + "%"]);
    }
    function setWifi(on) {
        wifiOn = on;
        Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"]);
        refreshSoon();
    }
    function toggleIme() {
        Quickshell.execDetached(["sh", "-c", "pgrep -x fcitx5 >/dev/null && exec fcitx5-remote -t"]);
        imeProc.running = true;
    }

    Timer { id: soon; interval: 1500; onTriggered: root.refresh() }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

    Process {
        id: statusProc
        command: [root.scripts + "/qs-status.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    root.gpu = j.gpu; root.vpnIf = j.vpnIf; root.vpnIp = j.vpnIp;
                    root.tuned = j.tuned; root.conservation = j.conservation;
                    if (!brightnessHold.running) root.brightness = j.brightness;
                    root.wifiOn = j.wifiOn; root.ssid = j.ssid; root.wifiSignal = j.wifiSignal;
                    root.ethernet = j.ethernet;
                } catch (e) { console.warn("qs-status:", e, text); }
            }
        }
    }
    // Không ghi đè slider độ sáng ngay sau khi người dùng kéo.
    Timer { id: brightnessHold; interval: 3000 }

    // fcitx5-remote -n → tên bộ gõ hiện tại (keyboard-us / unikey / bamboo).
    // Chỉ hỏi khi fcitx5 ĐANG chạy: gọi fcitx5-remote khi chưa có fcitx5 sẽ làm D-Bus tự
    // khởi động fcitx5 — trên bus dùng chung với phiên khác (vd. KDE dùng IBus) nó sẽ
    // chiếm bộ gõ của phiên đó.
    Timer { interval: 1000; running: true; repeat: true; onTriggered: if (!imeProc.running) imeProc.running = true }
    Process {
        id: imeProc
        command: ["sh", "-c", "pgrep -x fcitx5 >/dev/null && exec fcitx5-remote -n"]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = text.trim();
                root.ime = (n === "" || n.startsWith("keyboard")) ? "E" : "V";
            }
        }
    }
}
