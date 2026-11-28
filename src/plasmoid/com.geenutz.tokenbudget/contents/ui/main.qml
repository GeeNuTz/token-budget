import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    // Replaced with the absolute collector path by install.sh
    readonly property string collector: "@@COLLECTOR@@"

    property var info: ({ ok: false })

    // ---- settings -------------------------------------------------------
    readonly property var cfg: plasmoid.configuration
    readonly property int titleSize: cfg.titleSize ?? 17
    readonly property int bigSize: cfg.bigSize ?? 20
    readonly property int bodySize: cfg.bodySize ?? 12
    readonly property int smallSize: cfg.smallSize ?? 9
    readonly property bool showBalance: cfg.showBalance ?? true
    readonly property bool showContext: cfg.showContext ?? true
    readonly property bool showTokens: cfg.showTokens ?? true
    readonly property bool showSession: cfg.showSession ?? true
    readonly property bool showAllTime: cfg.showAllTime ?? true
    readonly property bool showRequests: cfg.showRequests ?? true
    readonly property bool showPeak: cfg.showPeak ?? true
    readonly property bool showPercent: cfg.showPercent ?? true
    readonly property color accent: cfg.accentColor ?? "#7aa2ff"
    readonly property color sessionColor: cfg.sessionColor ?? "#52e0a4"
    readonly property color allTimeColor: cfg.allTimeColor ?? "#f2b134"
    readonly property color dimColor: Qt.rgba(1, 1, 1, 0.55)

    // ---- derived numbers ------------------------------------------------
    readonly property real pct: info.ok ? info.pct : 0
    readonly property real balance: info.balanceUsd ?? 0
    readonly property real sessionCost: info.sessionCostUsd ?? 0
    readonly property real allTimeCost: info.totals ? (info.totals.costUsd ?? 0) : 0
    // Share of the money you can see: session spend against what is left;
    // lifetime spend against everything that passed through (spent + left).
    readonly property real sessionOfBalance: balance > 0 ? (sessionCost / balance) * 100 : 0
    readonly property real allTimeOfTotal: (allTimeCost + balance) > 0
        ? (allTimeCost / (allTimeCost + balance)) * 100 : 0

    readonly property color barColor:
        pct >= 90 ? "#ff5c7a" :
        pct >= 70 ? "#f2b134" :
                    accent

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
        if (n >= 1e9) return (n / 1e9).toFixed(2) + "B"
        if (n >= 1e6) return (n / 1e6).toFixed(1) + "M"
        if (n >= 1e3) return (n / 1e3).toFixed(1) + "k"
        return String(Math.round(n))
    }

    function dollars(x) {
        if (!isFinite(x)) return "—"
        return "$" + Number(x).toFixed(2)
    }

    function pct1(x) {
        if (!isFinite(x)) return "—"
        return Number(x).toFixed(1) + "%"
    }

    // ---- compact (panel) ------------------------------------------------
    compactRepresentation: Item {
        implicitWidth: 176
        implicitHeight: 64
        Layout.minimumWidth: 130

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 4
            spacing: 1

            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                PlasmaComponents3.Label {
                    text: "DEEPSEEK"
                    font.pixelSize: Math.max(6, root.smallSize - 1)
                    font.letterSpacing: 1.2
                    opacity: 0.65
                }
                Item { Layout.fillWidth: true }
                PlasmaComponents3.Label {
                    text: root.info.ok && root.showBalance ? root.dollars(root.balance) : ""
                    visible: root.showBalance
                    font.pixelSize: Math.max(8, root.smallSize + 1)
                    font.bold: true
                    color: root.accent
                }
                PlasmaComponents3.Label {
                    text: root.info.ok ? root.pct1(root.pct) : "—"
                    font.pixelSize: Math.max(8, root.smallSize + 2)
                    font.bold: true
                    color: root.barColor
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 6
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
                      ? root.shortNum(root.info.remaining) + " left · " + root.dollars(root.sessionCost)
                      : "no session"
                font.pixelSize: Math.max(7, root.smallSize)
                opacity: 0.7
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
        }
    }

    // ---- popup ----------------------------------------------------------
    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: 340
        Layout.preferredHeight: implicitHeight
        spacing: 6

        // header
        RowLayout {
            Layout.fillWidth: true
            PlasmaComponents3.Label {
                text: "DeepSeek usage"
                font.pixelSize: root.titleSize
                font.bold: true
                color: root.accent
            }
            Item { Layout.fillWidth: true }
            PlasmaComponents3.Label {
                text: root.info.ok && root.info.balanceLive ? "live" : "copied"
                visible: root.showBalance
                font.pixelSize: root.smallSize
                opacity: 0.6
            }
        }

        // 1. balance first, biggest thing in the popup
        PlasmaComponents3.Label {
            visible: root.showBalance && root.info.ok
            text: root.dollars(root.balance)
            font.pixelSize: root.bigSize + 8
            font.bold: true
            color: root.accent
            Layout.fillWidth: true
        }
        PlasmaComponents3.Label {
            visible: root.showBalance && root.info.ok
            text: "balance · " + root.currencyLabel()
            font.pixelSize: root.smallSize
            opacity: 0.7
            Layout.fillWidth: true
        }

        // 2. context bar
        Rectangle {
            visible: root.showContext
            Layout.fillWidth: true
            Layout.preferredHeight: 8
            radius: 4
            color: Qt.rgba(1, 1, 1, 0.12)
            Rectangle {
                width: parent.width * Math.min(1, root.pct / 100)
                height: parent.height
                radius: 4
                color: root.barColor
                Behavior on width { NumberAnimation { duration: 400 } }
            }
        }
        RowLayout {
            visible: root.showContext
            Layout.fillWidth: true
            PlasmaComponents3.Label {
                text: root.info.ok ? Math.round(root.pct) + "% context used" : "waiting for session"
                font.pixelSize: root.bodySize
                font.bold: true
                color: root.barColor
            }
            Item { Layout.fillWidth: true }
            PlasmaComponents3.Label {
                visible: root.showTokens
                text: root.info.ok
                      ? root.shortNum(root.info.remaining) + " left"
                      : ""
                font.pixelSize: root.smallSize
                opacity: 0.75
            }
        }
        PlasmaComponents3.Label {
            visible: root.showTokens && root.info.ok
            text: root.shortNum(root.info.usage) + " / " + root.shortNum(root.info.window) + " tokens"
            font.pixelSize: root.smallSize
            opacity: 0.55
            Layout.fillWidth: true
        }

        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Qt.rgba(1, 1, 1, 0.10) }

        // 3. this session
        PlasmaComponents3.Label {
            visible: root.showSession && root.info.ok
            text: "THIS SESSION"
            font.pixelSize: Math.max(7, root.smallSize - 1)
            font.letterSpacing: 1
            opacity: 0.5
        }
        RowLayout {
            visible: root.showSession && root.info.ok
            Layout.fillWidth: true
            PlasmaComponents3.Label {
                text: root.dollars(root.sessionCost)
                font.pixelSize: root.bigSize
                font.bold: true
                color: root.sessionColor
            }
            PlasmaComponents3.Label {
                visible: root.showPercent && root.showBalance
                text: root.pct1(root.sessionOfBalance) + " of balance"
                font.pixelSize: root.smallSize
                color: root.sessionColor
                opacity: 0.9
            }
            Item { Layout.fillWidth: true }
        }
        PlasmaComponents3.Label {
            visible: root.showSession && root.info.ok
            text: root.info.sessionLine || ""
            font.pixelSize: root.smallSize
            opacity: 0.8
            Layout.fillWidth: true
            wrapMode: Text.Wrap
        }

        // 4. all time
        PlasmaComponents3.Label {
            visible: root.showAllTime && root.info.ok
            text: "ALL TIME"
            font.pixelSize: Math.max(7, root.smallSize - 1)
            font.letterSpacing: 1
            opacity: 0.5
        }
        RowLayout {
            visible: root.showAllTime && root.info.ok
            Layout.fillWidth: true
            PlasmaComponents3.Label {
                text: root.dollars(root.allTimeCost)
                font.pixelSize: root.bigSize
                font.bold: true
                color: root.allTimeColor
            }
            PlasmaComponents3.Label {
                visible: root.showPercent && root.showBalance
                text: root.pct1(root.allTimeOfTotal) + " of spend"
                font.pixelSize: root.smallSize
                color: root.allTimeColor
                opacity: 0.9
            }
            Item { Layout.fillWidth: true }
        }
        PlasmaComponents3.Label {
            visible: root.showAllTime && root.info.ok
            text: root.info.totals
                  ? root.shortNum(root.info.totals.totalTokens) + " tokens"
                    + (root.showRequests ? "  ·  " + root.info.totals.requests + " requests" : "")
                  : ""
            font.pixelSize: root.smallSize
            opacity: 0.8
            Layout.fillWidth: true
            wrapMode: Text.Wrap
        }

        // 5. price window
        Rectangle {
            visible: root.showPeak && root.info.ok
            Layout.fillWidth: true
            Layout.preferredHeight: peakRow.implicitHeight + 8
            radius: 4
            color: root.info.peak && root.info.peak.offPeak
                   ? Qt.rgba(0.32, 0.88, 0.64, 0.18)
                   : Qt.rgba(0.95, 0.69, 0.20, 0.16)
            RowLayout {
                id: peakRow
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: 4
                PlasmaComponents3.Label {
                    text: root.info.peak && root.info.peak.offPeak ? "off-peak" : "peak"
                    font.pixelSize: root.smallSize
                    font.bold: true
                    color: root.info.peak && root.info.peak.offPeak ? root.sessionColor : root.allTimeColor
                }
                PlasmaComponents3.Label {
                    text: root.info.peak
                          ? (root.info.peak.offPeak
                              ? Math.round((1 - root.info.peak.discount) * 100) + "% cheaper right now"
                              : "full price until " + root.info.peak.startUtc + " UTC")
                          : ""
                    font.pixelSize: root.smallSize
                    opacity: 0.85
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
        }

        Item { Layout.fillHeight: true }
    }

    function currencyLabel() {
        return info.balanceCurrency || "USD"
    }
}
