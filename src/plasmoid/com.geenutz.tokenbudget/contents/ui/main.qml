import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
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
    property bool showSettings: false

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

    // ---- themes ----------------------------------------------------------
    readonly property var themes: ({
        // A theme owns its foreground *and* background: the popup is painted from `bg`,
        // so light is genuinely light instead of dark text on a dark panel.
        "dark":     { accent: "#7aa2ff", session: "#52e0a4", allTime: "#f2b134", bg: "#15171c", text: "#ffffff" },
        "light":    { accent: "#2f5fd0", session: "#12805a", allTime: "#9a6206", bg: "#f4f6f9", text: "#14161c" },
        "aetheris": { accent: "#b07cff", session: "#5cf2d0", allTime: "#ff9f43", bg: "#14121c", text: "#f2eaff" },
        "comfy":    { accent: "#8ce99a", session: "#ff8fb1", allTime: "#ffd43b", bg: "#1a201c", text: "#f2fff5" },
        "sapphire": { accent: "#3fb6ff", session: "#6ef2a0", allTime: "#ffd166", bg: "#0d1622", text: "#eaf6ff" },
        "custom":   { accent: "#7aa2ff", session: "#52e0a4", allTime: "#f2b134", bg: "#15171c", text: "#ffffff" }
    })
    readonly property var palette: themes[cfg.theme ?? "dark"] ?? themes.dark

    readonly property bool useTheme: cfg.useThemeColor ?? false
    readonly property string themeName: cfg.theme ?? "dark"
    readonly property bool customColors: themeName === "custom"
    property bool revealKey: false
    readonly property color accent: useTheme ? Kirigami.Theme.highlightColor : (customColors ? (cfg.accentColor ?? palette.accent) : palette.accent)
    readonly property color sessionColor: useTheme ? Kirigami.Theme.positiveTextColor : (customColors ? (cfg.sessionColor ?? palette.session) : palette.session)
    readonly property color allTimeColor: useTheme ? Kirigami.Theme.neutralTextColor : (customColors ? (cfg.allTimeColor ?? palette.allTime) : palette.allTime)
    readonly property color primaryText: useTheme ? Kirigami.Theme.textColor : palette.text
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
    fullRepresentation: Rectangle {
        Layout.preferredWidth: 360
        Layout.preferredHeight: inner.implicitHeight + 20
        radius: 12
        color: root.palette.bg

    ColumnLayout {
        id: inner
        anchors.fill: parent
        anchors.margins: 10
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
            PlasmaComponents3.ToolButton {
                text: root.showSettings ? "✕ Settings" : "⚙ Settings"
                font.pixelSize: root.smallSize
                onClicked: root.showSettings = !root.showSettings
                PlasmaComponents3.ToolTip { text: "API key, sections, sizes" }
            }
            PlasmaComponents3.Label {
                visible: root.showBalance
                text: root.info.balanceStale
                    ? "as of " + (root.info.balanceAt ? root.info.balanceAt.slice(11, 16) : "earlier") + " UTC"
                    : (root.info.balanceLive ? "live" : "baseline")
                font.pixelSize: root.smallSize
                opacity: 0.6
            }
        }


        PlasmaComponents3.Label {
            visible: !root.showSettings && !(root.cfg.apiKey ?? "")
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "No API key yet — press ⚙ Settings to add one; without it the balance is only the last copied number."
            font.pixelSize: root.smallSize
            opacity: 0.7
        }

        // ---- settings, inside the widget (no Plasma dialog needed) --------
        Rectangle {
            visible: root.showSettings
            Layout.fillWidth: true
            implicitHeight: settings.implicitHeight + 20
            radius: 8
            color: Qt.rgba(1, 1, 1, 0.06)

            ColumnLayout {
                id: settings
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                PlasmaComponents3.Label { text: "Theme"; font.pixelSize: root.smallSize; opacity: 0.7 }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Repeater {
                        model: ["dark", "light", "aetheris", "comfy", "sapphire", "custom"]
                        PlasmaComponents3.ToolButton {
                            text: modelData
                            font.pixelSize: root.smallSize
                            checkable: true
                            checked: (root.cfg.theme ?? "dark") === modelData
                            onClicked: root.cfg.theme = modelData
                        }
                    }
                }


                RowLayout {
                    visible: root.customColors
                    Layout.fillWidth: true
                    spacing: 4
                    PlasmaComponents3.Button {
                        text: "Accent"; font.pixelSize: root.smallSize
                        onClicked: { dlg.target = "accent"; dlg.selectedColor = root.cfg.accentColor ?? "#7aa2ff"; dlg.open() }
                    }
                    PlasmaComponents3.Button {
                        text: "Session"; font.pixelSize: root.smallSize
                        onClicked: { dlg.target = "session"; dlg.selectedColor = root.cfg.sessionColor ?? "#52e0a4"; dlg.open() }
                    }
                    PlasmaComponents3.Button {
                        text: "All time"; font.pixelSize: root.smallSize
                        onClicked: { dlg.target = "allTime"; dlg.selectedColor = root.cfg.allTimeColor ?? "#f2b134"; dlg.open() }
                    }
                }

                ColorDialog {
                    id: dlg
                    property string target: "accent"
                    onAccepted: {
                        if (target === "accent") root.cfg.accentColor = selectedColor
                        else if (target === "session") root.cfg.sessionColor = selectedColor
                        else root.cfg.allTimeColor = selectedColor
                    }
                }

                PlasmaComponents3.Label { text: "Model label"; font.pixelSize: root.smallSize; opacity: 0.7 }
                PlasmaComponents3.TextField {
                    Layout.fillWidth: true
                    font.pixelSize: root.smallSize
                    placeholderText: "flash / pro"
                    text: root.cfg.modelName ?? "flash"
                    onEditingFinished: root.cfg.modelName = text
                }

                PlasmaComponents3.Label { text: "API key"; font.pixelSize: root.smallSize; opacity: 0.7 }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    PlasmaComponents3.TextField {
                        id: keyField
                        Layout.fillWidth: true
                        font.pixelSize: root.smallSize
                        placeholderText: "sk-… (stored in the widget config)"
                        echoMode: root.revealKey ? TextInput.Normal : TextInput.Password
                        text: root.cfg.apiKey ?? ""
                        onEditingFinished: root.cfg.apiKey = text
                    }
                    PlasmaComponents3.ToolButton {
                        text: root.revealKey ? "🙈" : "👁"
                        font.pixelSize: root.smallSize
                        onClicked: root.revealKey = !root.revealKey
                        PlasmaComponents3.ToolTip { text: root.revealKey ? "Hide the key" : "Show the key" }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 2
                    PlasmaComponents3.CheckBox { text: "Balance"; checked: root.showBalance; onClicked: root.cfg.showBalance = checked; font.pixelSize: root.smallSize }
                    PlasmaComponents3.CheckBox { text: "Session"; checked: root.showSession; onClicked: root.cfg.showSession = checked; font.pixelSize: root.smallSize }
                    PlasmaComponents3.CheckBox { text: "All time"; checked: root.showAllTime; onClicked: root.cfg.showAllTime = checked; font.pixelSize: root.smallSize }
                    PlasmaComponents3.CheckBox { text: "Context"; checked: root.showContext; onClicked: root.cfg.showContext = checked; font.pixelSize: root.smallSize }
                    PlasmaComponents3.CheckBox { text: "Peak"; checked: root.showPeak; onClicked: root.cfg.showPeak = checked; font.pixelSize: root.smallSize }
                    PlasmaComponents3.CheckBox { text: "Percent"; checked: root.showPercent; onClicked: root.cfg.showPercent = checked; font.pixelSize: root.smallSize }
                }

                PlasmaComponents3.Label { text: "Big number size: " + Math.round(root.cfg.bigSize ?? 30); font.pixelSize: root.smallSize; opacity: 0.7 }
                PlasmaComponents3.Slider {
                    Layout.fillWidth: true
                    from: 20; to: 48; stepSize: 1
                    value: root.cfg.bigSize ?? 30
                    onMoved: root.cfg.bigSize = Math.round(value)
                }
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

        Meta {
            visible: root.okay && root.info.spentSinceBaselineUsd > 0
            Layout.fillWidth: true
            pixel: root.smallSize
            copy: "spent $" + Number(root.info.spentSinceBaselineUsd).toFixed(2) + " since the $"
                  + Number(root.info.balanceBaselineUsd).toFixed(2) + " baseline"
            tone: Qt.rgba(1, 1, 1, 0.5)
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
            visible: root.okay && root.info.peakSchedule !== undefined
            pixel: root.smallSize
            copy: (root.info.peak
                   ? "PEAK " + root.info.peakSchedule.peakStart + "–" + root.info.peakSchedule.peakEnd
                     + " · OFF-PEAK " + root.info.peakSchedule.offStart + "–" + root.info.peakSchedule.offEnd
                   : "")
                  + "  (" + (root.info.peakSchedule ? root.info.peakSchedule.zone : "") + ")"
            tone: Qt.rgba(1, 1, 1, 0.6)
        }
        Meta {
            visible: root.okay
            pixel: root.smallSize
            copy: "model: " + (root.cfg.modelName ?? "flash") + (root.info.model ? " (session: " + root.info.model + ")" : "")
            tone: Qt.rgba(1, 1, 1, 0.6)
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
        SectionTitle { visible: root.showAllTime && root.okay; text: "LAST " + ((root.info.totals && root.info.totals.windowDays) || 30) + " DAYS"; pixel: root.smallSize }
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
                  + (root.info.totals && root.info.totals.allTime && root.info.totals.allTime.calls !== root.info.totals.calls
                      ? " · all time " + root.shortNum(root.info.totals.allTime.totalTokens) : "")
                  + (root.showRequests && root.info.totals ? " · " + root.info.totals.requests + " requests" : "")
        }

        Item { Layout.fillHeight: true }
    }
    }
}
