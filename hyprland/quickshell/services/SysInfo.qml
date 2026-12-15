pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// Trạng thái hệ thống không có sẵn API trong Quickshell (GPU, VPN, tuned, conservation,
// độ sáng, Wi-Fi) — lấy từ scripts/qs-status.sh (5s/lần, 15s khi chạy pin) + fcitx5 (1s/lần).
Singleton {
    id: root

    readonly property string scripts: Quickshell.env("HOME") + "/.local/share/cupertino-plasma/hyprland/scripts"
    // Thư mục Desktop theo ngôn ngữ máy (xdg-user-dir), cho icon trên màn hình nền
    property string desktopDir: Quickshell.env("HOME") + "/Desktop"
    Process {
        running: true
        command: ["xdg-user-dir", "DESKTOP"]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = text.trim();
                if (d !== "" && d !== Quickshell.env("HOME")) root.desktopDir = d;
            }
        }
    }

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

    // Đang cắm sạc? Lấy thẳng từ UPower (D-Bus, đổi ngay khi cắm / rút) — không đoán theo trạng thái pin.
    readonly property bool onAC: !UPower.onBattery
    // Vừa bấm Hiệu năng cao khi chưa cắm sạc → các nơi hiển thị nhắc "Cắm sạc…" trong vài giây
    property bool needACHint: false
    Timer { id: hintTimer; interval: 4000; onTriggered: root.needACHint = false }
    // Rút sạc khi đang Hiệu năng cao → về Tự động (như laptop: hiệu năng cao chỉ khi có nguồn)
    onOnACChanged: enforcePower()
    function enforcePower() {
        if (!onAC && powerMode === "performance") setPowerMode("balanced");
    }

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
        if (mode === "performance" && !onAC) { needACHint = true; hintTimer.restart(); return; }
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
    }

    Timer { id: soon; interval: 1500; onTriggered: root.refresh() }
    // chạy pin: 15 giây/lần cho CPU ngủ lâu hơn (đổi độ sáng, Wi-Fi… trong Control Center vẫn cập nhật ngay)
    Timer { interval: root.onAC ? 5000 : 15000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

    Process {
        id: statusProc
        command: [root.scripts + "/qs-status.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    root.gpu = j.gpu; root.vpnIf = j.vpnIf; root.vpnIp = j.vpnIp;
                    root.tuned = j.tuned; root.conservation = j.conservation;
                    root.enforcePower();   // ai đó bật hiệu năng cao (tuned-adm…) khi đang chạy pin
                    if (!brightnessHold.running) root.brightness = j.brightness;
                    root.wifiOn = j.wifiOn; root.ssid = j.ssid; root.wifiSignal = j.wifiSignal;
                    root.ethernet = j.ethernet;
                } catch (e) { console.warn("qs-status:", e, text); }
            }
        }
    }
    // Không ghi đè slider độ sáng ngay sau khi người dùng kéo.
    Timer { id: brightnessHold; interval: 3000 }

    // Chỉ báo E/V: scripts/ime-watch.py chạy suốt, hỏi fcitx5 qua D-Bus trong tiến trình và chỉ in
    // khi đổi (trước đây mỗi giây bật sh + pgrep + fcitx5-remote ≈ 2% CPU liên tục).
    // Không tự khởi động fcitx5 (xem ghi chú trong script).
    Process {
        id: imeProc
        running: true
        command: [root.scripts + "/ime-watch.py"]
        stdout: SplitParser { onRead: line => { const v = line.trim(); if (v === "E" || v === "V") root.ime = v } }
        onExited: imeRestart.restart()
    }
    Timer { id: imeRestart; interval: 3000; onTriggered: imeProc.running = true }
}
