import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

// System Settings → Cài đặt chung → Ứng dụng mặc định (xdg-mime qua scripts/default-apps.sh).
Column {
    id: root
    spacing: 22
    readonly property string script: SysInfo.scripts + "/default-apps.sh"

    // mime đầu tiên dùng để liệt kê / đọc mặc định; đặt mặc định thì áp cho cả danh sách
    readonly property var kinds: [
        { id: "web", name: Tr.t("Web browser", "Trình duyệt web"), icon: 0xF059F,
          mimes: ["x-scheme-handler/https", "x-scheme-handler/http", "text/html", "application/xhtml+xml"] },
        { id: "mail", name: Tr.t("Email", "Email"), icon: 0xF01EE, mimes: ["x-scheme-handler/mailto"] },
        { id: "files", name: Tr.t("Files", "Tệp"), icon: 0xF024B, mimes: ["inode/directory"] },
        { id: "text", name: Tr.t("Text editor", "Trình soạn thảo"), icon: 0xF0219, mimes: ["text/plain"] },
        { id: "pdf", name: "PDF", icon: 0xF0226, mimes: ["application/pdf"] },
        { id: "image", name: Tr.t("Photos", "Ảnh"), icon: 0xF02E9,
          mimes: ["image/jpeg", "image/png", "image/webp", "image/gif"] },
        { id: "music", name: Tr.t("Music", "Nhạc"), icon: 0xF075A,
          mimes: ["audio/mpeg", "audio/flac", "audio/ogg", "audio/x-wav", "audio/mp4"] },
        { id: "video", name: "Video", icon: 0xF0567,
          mimes: ["video/mp4", "video/x-matroska", "video/webm", "video/quicktime"] }
    ]

    component KindRow: SRow {
        id: kr
        required property var modelData
        property var apps: []
        property string current: ""
        iconCode: modelData.icon; iconTint: "#8e8e93"
        title: modelData.name
        function load() { if (!lister.running) lister.running = true }
        Component.onCompleted: load()
        Process {
            id: lister
            command: ["sh", "-c", "\"$0\" get \"$1\"; echo ---; \"$0\" list \"$1\"", root.script, kr.modelData.mimes[0]]
            stdout: StdioCollector {
                onStreamFinished: {
                    const parts = text.split("---\n");
                    kr.current = (parts[0] || "").trim();
                    const apps = [];
                    for (const l of (parts[1] || "").split("\n")) {
                        const t = l.indexOf("\t");
                        if (t > 0) apps.push({ value: l.slice(0, t), label: l.slice(t + 1) });
                    }
                    apps.sort((a, b) => a.label.localeCompare(b.label));
                    if (kr.current !== "" && !apps.some(a => a.value === kr.current))
                    {
                        const e = DesktopEntries.byId(kr.current.replace(/\.desktop$/, ""));
                        apps.unshift({ value: kr.current, label: e && e.name ? e.name : kr.current.replace(/\.desktop$/, "") });
                    }
                    kr.apps = apps;
                }
            }
        }
        Process {
            id: setter
            onExited: kr.load()
        }
        SSelect {
            implicitWidth: 220
            options: kr.apps
            value: kr.current
            placeholder: kr.apps.length === 0 ? Tr.t("No apps", "Chưa có app") : Tr.t("Not set", "Chưa đặt")
            enabled: kr.apps.length > 0
            onPicked: v => {
                kr.current = v;
                setter.command = [root.script, "set", v].concat(kr.modelData.mimes);
                setter.running = true;
            }
        }
    }

    SHero {
        code: 0xF003B; tint: "#8e8e93"
        title: Tr.t("Default Apps", "Ứng dụng mặc định")
        text: Tr.t("Choose which app opens links, folders and files.", "Chọn app mở liên kết, thư mục và tệp.")
    }
    SGroup {
        Repeater { model: root.kinds; KindRow {} }
    }
}
