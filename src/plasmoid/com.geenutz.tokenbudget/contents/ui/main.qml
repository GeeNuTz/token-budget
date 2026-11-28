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

    readonly property var cfg: plasmoid.configuration
    readonly property int titleSize: cfg.titleSize ?? 15
    readonly property int bodySize: cfg.bodySize ?? 12
    readonly property int smallSize: cfg.smallSize ?? 9
    readonly property bool showContext: cfg.showContext ?? true
    readonly property bool showTokens: cfg.showTokens ?? true
    readonly property bool showSession: cfg.showSession ?? true
    readonly property bool showAllTime: cfg.showAllTime ?? true
    readonly property bool showRequests: cfg.showRequests ?? true
    readonly property bool showBalance: cfg.showBalance ?? true
    readonly property bool showPeak: cfg.showPeak ?? true

    readonly property real pct: info.ok ? info.pct : 0
    readonly property color barColor:
        pct >= 90 ? "#ff6b6b" :
        pct >= 70 ? "#ffb454" :
                    "#52e0a4"

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: [root.collector]
        interval: Math.max(5, root.cfg.refreshSeconds ?? 30) * 1000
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
                    font.pixelSize: Math.max(6, root.smallSize - 1)
                    font.letterSpacing: 1
                    opacity: 0.7
                }
                Item { Layout.fillWidth: true }
                PlasmaComponents3.Label {
                    text: root.info.ok ? root.pct.toFixed(1) + "%" : "—"
                    font.pixelSize: Math.max(8, root.smallSize + 2)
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
                font.pixelSize: root.smallSize
                opacity: 0.7
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            PlasmaComponents3.Label {
                visible: root.info.ok && root.info.totals !== undefined
                text: root.info.ok && root.info.totals
                      ? root.info.totals.totalLabel + " · " + (root.info.totals.costNowLabel || root.info.totals.costLabel)
                      : ""
                font.pixelSize: Math.max(7, root.smallSize - 1)
                opacity: 0.55
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
        }
    }

    fullRepresentation: ColumnLayout {
        id: full
        Layout.preferredWidth: 320
        Layout.preferredHeight: implicitHeight
        spacing: 8

        PlasmaComponents3.Label {
            text: "DeepSeek usage"
            font.bold: true
            font.pixelSize: root.titleSize
        }

        PlasmaComponents3.ProgressBar {
            visible: root.showContext
            Layout.fillWidth: true
            from: 0
            to: 100
            value: root.pct
        }

        PlasmaComponents3.Label {
            text: root.info.ok
                  ? Math.round(root.pct) + "% of context used"
                  : (root.info.error || "waiting for session")
            visible: root.showContext
            font.pixelSize: root.bodySize + 1
            font.bold: true
            Layout.fillWidth: true
        }

        PlasmaComponents3.Label {
            text: root.info.ok
                  ? root.shortNum(root.info.remaining) + " tokens left  ·  " + root.shortNum(root.info.usage) + " / " + root.shortNum(root.info.window)
                  : ""
            visible: root.showTokens
            font.pixelSize: root.bodySize
            opacity: 0.8
            Layout.fillWidth: true
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Qt.rgba(1, 1, 1, 0.12)
        }

        PlasmaComponents3.Label {
            visible: root.showSession && root.info.ok
            text: "This session"
            font.pixelSize: root.smallSize
            opacity: 0.65
        }
        PlasmaComponents3.Label {
            visible: root.showSession && root.info.ok
            text: root.info.ok ? (root.info.sessionCostLabel || "—") : ""
            font.pixelSize: root.bodySize
            font.bold: true
            Layout.fillWidth: true
        }
        PlasmaComponents3.Label {
            visible: root.showSession && root.info.ok
            text: root.info.ok ? (root.info.sessionLine || "") : ""
            font.pixelSize: root.smallSize
            opacity: 0.85
            Layout.fillWidth: true
            wrapMode: Text.Wrap
        }

        PlasmaComponents3.Label {
            visible: root.showAllTime && root.info.ok && root.info.totals !== undefined
            text: "All time"
            font.pixelSize: root.smallSize
            opacity: 0.65
        }
        PlasmaComponents3.Label {
            visible: root.showAllTime && root.info.ok && root.info.totals !== undefined
            text: root.info.ok && root.info.totals
                  ? (root.info.totals.costNowLabel || root.info.totals.costLabel) + "  ·  " + root.info.totals.totalLabel + " tokens"
                  : ""
            font.pixelSize: root.bodySize
            font.bold: true
            Layout.fillWidth: true
            wrapMode: Text.Wrap
        }
        PlasmaComponents3.Label {
            visible: root.showRequests && root.info.ok && root.info.totals !== undefined
            text: root.info.ok && root.info.totals && root.info.totals.requests !== undefined
                  ? root.info.totals.requests + " API requests"
                  : ""
            font.pixelSize: root.smallSize
            opacity: 0.8
            Layout.fillWidth: true
        }

        PlasmaComponents3.Label {
            visible: root.showBalance && root.info.ok && root.info.balanceUsd != null
            font.pixelSize: root.bodySize
            opacity: 0.85
            text: root.info.balanceUsd != null
                  ? "balance: $" + Number(root.info.balanceUsd).toFixed(2)
                    + (root.info.balanceLive ? "  ·  live" : "  ·  copied")
                  : ""
        }

        PlasmaComponents3.Label {
            visible: root.showPeak && root.info.ok && root.info.peak !== undefined
            font.pixelSize: root.smallSize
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
