import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

// DSH Usage — DeepSeek Harness usage, balance and spend share.
//
// Reading order is fixed on purpose: what is left, what this session has cost,
// whether the price is high right now, then context and lifetime figures.
PlasmoidItem {
    id: root

    // Replaced with the absolute collector path by install.sh
    readonly property string collector: "@@COLLECTOR@@"
    property var info: ({ ok: false })

    // ---- settings --------------------------------------------------------
    readonly property var cfg: plasmoid.configuration
    readonly property int smallSize: cfg.smallSize ?? 11
    readonly property int bodySize: cfg.bodySize ?? 14
    readonly property int titleSize: cfg.titleSize ?? 20
    readonly property int bigSize: cfg.bigSize ?? 30

    readonly property bool showBalance: cfg.showBalance ?? true
    readonly property bool showContext: cfg.showContext ?? true
    readonly property bool showTokens: cfg.showTokens ?? true
    readonly property bool showSession: cfg.showSession ?? true
    readonly property bool showAllTime: cfg.showAllTime ?? true
    readonly property bool showRequests: cfg.showRequests ?? true
    readonly property bool showPeak: cfg.showPeak ?? true
    readonly property bool showPercent: cfg.showPercent ?? true

    readonly property bool useTheme: cfg.useThemeColor ?? false
    readonly property color accent: useTheme ? Kirigami.Theme.highlightColor : (cfg.accentColor ?? "#7aa2ff")
    readonly property color sessionColor: useTheme ? Kirigami.Theme.positiveTextColor : (cfg.sessionColor ?? "#52e0a4")
    readonly property color allTimeColor: useTheme ? Kirigami.Theme.neutralTextColor : (cfg.allTimeColor ?? "#f2b134")
    readonly property color primaryText: useTheme ? Kirigami.Theme.textColor : "white"
    readonly property color peakColor: "#ff5c7a"
    readonly property color offPeakColor: "#52e0a4"

    // ---- numbers ---------------------------------------------------------
    readonly property real pct: info.ok ? info.pct : 0
    readonly property real balance: info.balanceUsd ?? 0
    readonly property real sessionCost: info.sessionCostUsd ?? 0
    readonly property real allTimeCost: info.totals ? (info.totals.costUsd ?? 0) : 0
    readonly property bool okay: info.ok === true
    readonly property bool isPeak: info.peak ? !info.peak.offPeak : false

    // Money you can still see vs money spent: the session is measured against
    // what is left, the lifetime total against spent + left.
    readonly property real sessionShare: balance > 0 ? (sessionCost / balance) * 100 : 0
    readonly property real lifetimeShare: (allTimeCost + balance) > 0
        ? (allTimeCost / (allTimeCost + balance)) * 100 : 0

    readonly property color contextColor:
        pct >= 90 ? peakColor :
        pct >= 70 ? allTimeColor :
                    accent

    function money(x) {
        return Number.isFinite(x) ? "$" + Number(x).toFixed(2) : "—"
    }

    function shortNum(n) {
        if (!Number.isFinite(n)) return "—"
        if (n >= 1e9) return (n / 1e9).toFixed(2) + "B"
        if (n >= 1e6) return (n / 1e6).toFixed(1) + "M"
        if (n >= 1e3) return (n / 1e3).toFixed(1) + "k"
        return String(Math.round(n))
    }

    function share(x) {
        return Number.isFinite(x) ? Number(x).toFixed(1) + "%" : "—"
    }

    // Small building blocks, so the popup below reads as a list of facts
    // rather than a wall of duplicated label properties.
    component SectionTitle: PlasmaComponents3.Label {
        property int pixel: 11
        font.pixelSize: Math.max(7, pixel - 1)
        font.letterSpacing: 1
        opacity: 0.5
    }

    component BigMoney: PlasmaComponents3.Label {
        property string amount
        property color tone
        property int pixel: 30
        text: amount
        color: tone
        font.pixelSize: pixel
        font.bold: true
    }

    component Meta: PlasmaComponents3.Label {
        property string copy
        property color tone: Qt.rgba(1, 1, 1, 0.8)
        property int pixel: 11
        text: copy
        color: tone
        font.pixelSize: pixel
        wrapMode: Text.Wrap
        Layout.fillWidth: true
    }

    component Divider: Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        color: Qt.rgba(1, 1, 1, 0.10)
    }

    component ProgressRow: Item {
        property real ratio
        property color tone
        Layout.fillWidth: true
        Layout.preferredHeight: 8
        Rectangle {
            anchors.fill: parent
            radius: 4
            color: Qt.rgba(1, 1, 1, 0.12)
        }
        Rectangle {
            width: parent.width * Math.min(1, parent.ratio / 100)
            height: parent.height
            radius: 4
            color: parent.tone
            Behavior on width { NumberAnimation { duration: 400 } }
        }
    }

    component PeakBadge: Rectangle {
        property bool peak
        property string detail
        property int pixel: 11
        Layout.fillWidth: true
        Layout.preferredHeight: peakRow.implicitHeight + 10
        radius: 5
        color: peak ? Qt.rgba(1.0, 0.36, 0.48, 0.20) : Qt.rgba(0.32, 0.88, 0.64, 0.18)

        RowLayout {
            id: peakRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 5
            spacing: 6
            PlasmaComponents3.Label {
                text: parent.parent.peak ? "PEAK HOURS" : "OFF-PEAK"
                font.pixelSize: parent.parent.pixel
                font.bold: true
                color: parent.parent.peak ? "#ff5c7a" : "#52e0a4"
            }
            Meta {
                copy: parent.parent.detail
                pixel: parent.parent.pixel
                tone: Qt.rgba(1, 1, 1, 0.8)
            }
        }
    }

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

    // ---- panel: one thin row --------------------------------------------
    compactRepresentation: Item {
        implicitWidth: 168
        implicitHeight: 30
        Layout.minimumWidth: 100

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 2
            anchors.rightMargin: 2
            spacing: 5
            PlasmaComponents3.Label {
                text: root.okay ? root.money(root.balance) : "—"
                visible: root.showBalance
                font.pixelSize: Math.max(11, root.smallSize + 2)
                font.bold: true
                color: root.accent
            }
            PlasmaComponents3.Label {
                text: root.okay ? Math.round(root.pct) + "%" : ""
                font.pixelSize: Math.max(8, root.smallSize)
                color: root.contextColor
            }
            ProgressRow {
                ratio: root.pct
                tone: root.contextColor
            }
        }
    }

    // ---- popup -----------------------------------------------------------
    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: 360
        Layout.preferredHeight: implicitHeight
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            PlasmaComponents3.Label {
                text: "DSH Usage"
                font.pixelSize: root.titleSize
                font.bold: true
                color: root.accent
            }
            Item { Layout.fillWidth: true }
            PlasmaComponents3.Label {
                visible: root.showBalance
                text: root.info.balanceLive ? "live" : "copied"
                font.pixelSize: root.smallSize
                opacity: 0.6
            }
        }

        // 1. what is left
        BigMoney {
            visible: root.showBalance && root.okay
            amount: root.money(root.balance)
            tone: root.accent
            pixel: root.bigSize
        }
        Meta {
            visible: root.showBalance && root.okay
            pixel: root.smallSize
            copy: "left · " + (root.info.balanceCurrency || "USD")
            tone: Qt.rgba(1, 1, 1, 0.55)
        }

        Divider { visible: root.okay }

        // 2. this session
        SectionTitle { visible: root.showSession && root.okay; text: "CURRENT SESH"; pixel: root.smallSize }
        BigMoney {
            visible: root.showSession && root.okay
            amount: root.money(root.sessionCost)
            tone: root.sessionColor
            pixel: root.bigSize
        }
        Meta {
            visible: root.showSession && root.okay && root.showPercent && root.showBalance
            pixel: root.smallSize
            copy: root.share(root.sessionShare) + " of what is left"
            tone: Qt.rgba(root.sessionColor.r, root.sessionColor.g, root.sessionColor.b, 0.85)
        }
        Meta {
            visible: root.showSession && root.okay
            pixel: root.smallSize
            copy: root.info.sessionLine || ""
        }

        // 3. price right now: red at peak, green off-peak
        PeakBadge {
            visible: root.showPeak && root.okay && root.info.peak !== undefined
            peak: root.isPeak
            detail: root.info.peak
                    ? (root.isPeak
                        ? "full price until " + root.info.peak.startLocal
                        : Math.round((1 - root.info.peak.discount) * 100) + "% off until " + root.info.peak.endLocal)
                    : ""
        }

        // 4. context
        SectionTitle { visible: root.showContext && root.okay; text: "CONTEXT"; pixel: root.smallSize }
        ProgressRow {
            visible: root.showContext && root.okay
            ratio: root.pct
            tone: root.contextColor
        }
        Meta {
            visible: root.showContext && root.okay
            pixel: root.smallSize
            copy: Math.round(root.pct) + "% used"
                  + (root.showTokens ? " · " + root.shortNum(root.info.remaining) + " left of "
                      + root.shortNum(root.info.window) : "")
            tone: root.contextColor
        }

        // 5. lifetime
        SectionTitle { visible: root.showAllTime && root.okay; text: "ALL TIME"; pixel: root.smallSize }
        BigMoney {
            visible: root.showAllTime && root.okay
            amount: root.money(root.allTimeCost)
            tone: root.allTimeColor
            pixel: root.bigSize
        }
        Meta {
            visible: root.showAllTime && root.okay
            pixel: root.smallSize
            copy: (root.showPercent && root.showBalance ? root.share(root.lifetimeShare) + " of total spend · " : "")
                  + (root.info.totals ? root.shortNum(root.info.totals.totalTokens) + " tokens" : "")
                  + (root.showRequests && root.info.totals ? " · " + root.info.totals.requests + " requests" : "")
        }

        Item { Layout.fillHeight: true }
    }
}
