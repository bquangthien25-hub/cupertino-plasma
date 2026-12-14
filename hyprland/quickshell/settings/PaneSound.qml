import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs
import qs.components
import qs.services

// System Settings → Âm thanh
Column {
    id: root
    spacing: 22
    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio && !n.isStream)
    readonly property var outputs: nodes.filter(n => n.isSink)
    readonly property var inputs: nodes.filter(n => !n.isSink && !(n.name || "").includes(".monitor"))
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: root.nodes }

    SGroup {
        title: Tr.t("Output", "Đầu ra")
        SRow {
            title: Tr.t("Output volume", "Âm lượng đầu ra")
            SSlider {
                implicitWidth: 260
                minIcon: 0xF057F; maxIcon: 0xF057E
                value: root.sink && root.sink.audio ? root.sink.audio.volume : 0
                onMoved: v => { if (root.sink && root.sink.audio) root.sink.audio.volume = v }
            }
            MacSwitch {
                checked: root.sink && root.sink.audio ? !root.sink.audio.muted : false
                onToggled: v => { if (root.sink && root.sink.audio) root.sink.audio.muted = !v }
            }
        }
        Repeater {
            model: root.outputs
            SRow {
                required property var modelData
                title: modelData.description || modelData.nickname || modelData.name
                clickable: true; chevron: false
                selected: root.sink === modelData
                onClicked: Pipewire.preferredDefaultAudioSink = modelData
                Glyph { visible: root.sink === modelData; code: 0xF012C; size: 16; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
    SGroup {
        title: Tr.t("Sound Effects", "Hiệu ứng âm thanh")
        SRow {
            title: Tr.t("Play sound on startup", "Phát âm thanh khi khởi động")
            subtitle: Tr.t("A short chime when you log in", "Tiếng chuông ngắn khi đăng nhập")
            SButton {
                text: Tr.t("Play", "Nghe thử")
                onClicked: Quickshell.execDetached([SysInfo.scripts + "/startup-sound.sh", "--now"])
            }
            MacSwitch { checked: Prefs.startupSound; onToggled: v => Prefs.set("startupSound", v ? "on" : "off") }
        }
    }
    SGroup {
        visible: root.inputs.length > 0
        title: Tr.t("Input", "Đầu vào")
        SRow {
            title: Tr.t("Input volume", "Âm lượng đầu vào")
            SSlider {
                implicitWidth: 260
                minIcon: 0xF036C; maxIcon: 0xF036C
                value: root.source && root.source.audio ? root.source.audio.volume : 0
                onMoved: v => { if (root.source && root.source.audio) root.source.audio.volume = v }
            }
            MacSwitch {
                checked: root.source && root.source.audio ? !root.source.audio.muted : false
                onToggled: v => { if (root.source && root.source.audio) root.source.audio.muted = !v }
            }
        }
        Repeater {
            model: root.inputs
            SRow {
                required property var modelData
                title: modelData.description || modelData.nickname || modelData.name
                clickable: true; chevron: false
                selected: root.source === modelData
                onClicked: Pipewire.preferredDefaultAudioSource = modelData
                Glyph { visible: root.source === modelData; code: 0xF012C; size: 16; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
}
