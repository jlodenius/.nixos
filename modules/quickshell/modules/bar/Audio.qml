import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import ".."

// Default sink volume; muted red, click → pavucontrol, scroll ±1%.
Item {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
    readonly property var connectedDevices: Bluetooth.devices.values.filter(device => device.connected)
    readonly property bool headphones: {
        if (!sink) return false
        const n = (sink.name || "").toLowerCase()
        const d = (sink.description || "").toLowerCase()
        return n.indexOf("bluez") >= 0 || d.indexOf("headphone") >= 0
            || d.indexOf("headset") >= 0
    }

    implicitWidth: visible ? row.implicitWidth + Theme.modulePadH * 2 : 0
    implicitHeight: parent ? parent.height : Theme.barHeight
    visible: sink !== null

    // Required for quickshell to subscribe to sink property changes.
    PwObjectTracker {
        objects: [sink]
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Quickshell.execDetached(["pavucontrol"])
        onWheel: wheel => {
            if (!root.sink || !root.sink.audio) return
            if (wheel.angleDelta.y === 0) return   // ignore horizontal scroll
            const step = wheel.angleDelta.y > 0 ? 0.01 : -0.01
            root.sink.audio.volume = Math.max(0, Math.min(1, root.sink.audio.volume + step))
        }
    }

    HoverHandler {
        id: bluetoothHover
        enabled: root.connectedDevices.length > 0
    }

    PopupWindow {
        anchor.item: root
        anchor.rect.width: root.width
        anchor.rect.height: root.height
        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom
        visible: root.visible && bluetoothHover.enabled && bluetoothHover.hovered
        implicitWidth: Math.min(batteryText.implicitWidth, 340) + 24
        implicitHeight: batteryText.implicitHeight + 16
        color: "transparent"
        mask: Region {}

        Rectangle {
            anchors.fill: parent
            color: Theme.bg
            radius: Theme.barRadius
            border.color: Theme.hairline

            BarText {
                id: batteryText
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 8
                anchors.bottomMargin: 8
                color: Theme.fg
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                text: root.connectedDevices.map(device => {
                    const battery = device.batteryAvailable
                        ? Math.round(device.battery * 100) + "%"
                        : "Battery unavailable"
                    return (device.name || device.address) + ": " + battery
                }).join("\n")
            }
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6

        BarText {
            text: {
                if (muted) return ""
                if (headphones) return ""
                return volume > 0.5 ? "" : ""
            }
            color: muted ? Theme.red : Theme.barFg
            anchors.verticalCenter: parent.verticalCenter
        }
        BarText {
            text: Math.round(volume * 100) + "%"
            color: muted ? Theme.red : Theme.barFg
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
