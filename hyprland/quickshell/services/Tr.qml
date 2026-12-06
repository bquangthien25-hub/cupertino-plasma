pragma Singleton
import QtQuick
import Quickshell

// Ngôn ngữ giao diện: tiếng Việt khi locale là vi_* (LANG/LC_MESSAGES), còn lại tiếng Anh.
// Ép ngôn ngữ: CUPERTINO_LANG=vi hoặc CUPERTINO_LANG=en.
// Dùng: Tr.t("English text", "Văn bản tiếng Việt")
Singleton {
    readonly property string lang: {
        const forced = Quickshell.env("CUPERTINO_LANG") || "";
        if (forced !== "") return forced.slice(0, 2).toLowerCase();
        const msg = Quickshell.env("LC_ALL") || Quickshell.env("LC_MESSAGES") || Quickshell.env("LANG") || Qt.locale().name;
        return msg.slice(0, 2).toLowerCase();
    }
    readonly property bool vi: lang === "vi"
    function t(en: string, vi: string): string { return this.vi ? vi : en }
}
