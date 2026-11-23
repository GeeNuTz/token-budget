import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    // Replaced with the absolute collector path by install.sh
    readonly property string collector: "@@COLLECTOR@@"

    property var info: ({ ok: false })

    readonly property real pct: info.ok ? info.pct : 0
    readonly property color barColor:
        pct >= 90 ? "#ff6b6b" :
        pct >= 70 ? "#ffb454" :
                    "#52e0a4"

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: [root.collector]
        interval: 30000
        onNewData: (source, data) => {
            try {
                root.info = JSON.parse(data["stdout"] || "{}")
            } catch (e) {
                root.info = { ok: false }
            }
        }
    }

    function shortNum(n) {
        if (!isFinite(n)) return "—"
        if (n >= 1e6) return (n / 1e6).toFixed(2) + "M"
        if (n >= 1e3) return (n / 1e3).toFixed(0) + "k"
        return String(Math.round(n))
    }

    compactRepresentation: Item {
        implicitWidth: 160
        implicitHeight: 62
        Layout.minimumWidth: 120

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 4
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                PlasmaComponents3.Label {
                    text: "TOKENS"
                    font.pixelSize: 8
                    font.letterSpacing: 1
                    opacity: 0.7
                }
                Item { Layout.fillWidth: true }
                PlasmaComponents3.Label {
                    text: root.info.ok ? root.pct.toFixed(1) + "%" : "—"
                    font.pixelSize: 11
                    font.bold: true
                    color: root.barColor
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 6
                radius: 3
                color: Qt.rgba(1, 1, 1, 0.12)
                Rectangle {
                    width: parent.width * Math.min(1, root.pct / 100)
                    height: parent.height
                    radius: 3
                    color: root.barColor
                    Behavior on width { NumberAnimation { duration: 400 } }
                }
            }

            PlasmaComponents3.Label {
                text: root.info.ok
                      ? root.shortNum(root.info.remaining) + " left"
                      : "no session"
                font.pixelSize: 9
                opacity: 0.7
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            PlasmaComponents3.Label {
                visible: root.info.ok && root.info.totals !== undefined
                text: root.info.ok && root.info.totals
                      ? root.info.totals.totalLabel + " · " + (root.info.totals.costNowLabel || root.info.totals.costLabel)
                      : ""
                font.pixelSize: 9
                opacity: 0.55
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
        }
    }

    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: 300
        Layout.preferredHeight: 240
        spacing: 8

        PlasmaComponents3.Label {
            text: "DeepSeek usage"
            font.bold: true
            font.pixelSize: 15
        }

        PlasmaComponents3.ProgressBar {
            Layout.fillWidth: true
            from: 0
            to: 100
            value: root.pct
        }

        PlasmaComponents3.Label {
            text: root.info.ok
                  ? Math.round(root.pct) + "% of context used"
                  : (root.info.error || "waiting for session")
            font.pixelSize: 13
            font.bold: true
            Layout.fillWidth: true
        }

        PlasmaComponents3.Label {
            text: root.info.ok
                  ? root.shortNum(root.info.remaining) + " tokens left  ·  " + root.shortNum(root.info.usage) + " / " + root.shortNum(root.info.window)
                  : ""
            font.pixelSize: 12
            opacity: 0.8
            Layout.fillWidth: true
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Qt.rgba(1, 1, 1, 0.12)
        }

        PlasmaComponents3.Label {
            visible: root.info.ok
            text: "This session"
            font.pixelSize: 12
            opacity: 0.65
        }
        PlasmaComponents3.Label {
            visible: root.info.ok
            text: root.info.ok ? (root.info.sessionCostLabel || "—") + "  ·  " + (root.info.sessionLine || "") : ""
            font.pixelSize: 14
            font.bold: true
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        PlasmaComponents3.Label {
            visible: root.info.ok && root.info.totals !== undefined
            text: "All time"
            font.pixelSize: 12
            opacity: 0.65
        }
        PlasmaComponents3.Label {
            visible: root.info.ok && root.info.totals !== undefined
            text: root.info.ok && root.info.totals
                  ? (root.info.totals.costNowLabel || root.info.totals.costLabel) + "  ·  " + root.info.totals.totalLabel + " tokens"
                  : ""
            font.pixelSize: 14
            font.bold: true
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        PlasmaComponents3.Label {
            visible: root.info.ok && root.info.balanceUsd !== undefined
            font.pixelSize: 12
            opacity: 0.8
            text: root.info.balanceUsd !== undefined
                  ? "balance: $" + Number(root.info.balanceUsd).toFixed(2) + "  ·  all-time est."
                  : ""
        }

        PlasmaComponents3.Label {
            visible: root.info.ok && root.info.peak !== undefined
            font.pixelSize: 11
            opacity: 0.7
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: root.info.peak
                  ? (root.info.peak.offPeak
                      ? "off-peak — " + Math.round((1 - root.info.peak.discount) * 100) + "% cheaper right now"
                      : "peak hours — full price until " + root.info.peak.startUtc + " UTC")
                  : ""
        }
        Item { Layout.fillHeight: true }
    }
}
