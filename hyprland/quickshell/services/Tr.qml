pragma Singleton
import QtQuick
import Quickshell

// Ngôn ngữ giao diện: tiếng Việt khi locale là vi_* (LANG/LC_MESSAGES), còn lại tiếng Anh.
// Chọn trong System Settings → General → Language (lưu ở Prefs), hoặc CUPERTINO_LANG=vi|en.
// Dùng: Tr.t("English text", "Văn bản tiếng Việt")
Singleton {
    readonly property string lang: {
        const forced = Prefs.lang;
        if (forced !== "" && forced !== "auto") return forced.slice(0, 2).toLowerCase();
        const msg = Quickshell.env("LC_ALL") || Quickshell.env("LC_MESSAGES") || Quickshell.env("LANG") || Qt.locale().name;
        return msg.slice(0, 2).toLowerCase();
    }
    readonly property bool vi: lang === "vi"
    function t(en: string, vi: string): string { return this.vi ? vi : en }
}
