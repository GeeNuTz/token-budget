import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami

// Settings window for DSH Usage. Same shape as the widget it configures:
// what to show, how big the text is, what colour each number uses.
Kirigami.ScrollablePage {
    id: page

    property alias cfg_theme: themeBox.currentText

    // ---- display ---------------------------------------------------------
    property alias cfg_showBalance: showBalance.checked
    property alias cfg_showContext: showContext.checked
    property alias cfg_showTokens: showTokens.checked
    property alias cfg_showSession: showSession.checked
    property alias cfg_showAllTime: showAllTime.checked
    property alias cfg_showRequests: showRequests.checked
    property alias cfg_showPeak: showPeak.checked
    property alias cfg_showPercent: showPercent.checked

    QQC2.ComboBox {
        id: themeBox
        Kirigami.FormData.label: "Theme"
        model: ["dark", "light", "aetheris", "comfy", "sapphire"]
    }

    // ---- sizes -----------------------------------------------------------
    property alias cfg_smallSize: smallSize.value
    property alias cfg_bodySize: bodySize.value
    property alias cfg_titleSize: titleSize.value
    property alias cfg_bigSize: bigSize.value

    // ---- colours ---------------------------------------------------------
    property string cfg_accentColor: "#7aa2ff"
    property string cfg_sessionColor: "#52e0a4"
    property string cfg_allTimeColor: "#f2b134"
    property alias cfg_useThemeColor: useThemeColor.checked
    property alias cfg_apiKey: apiKey.text

    function setSizes(small, body, title, big) {
        smallSize.value = small
        bodySize.value = body
        titleSize.value = title
        bigSize.value = big
    }

    // ---- refresh ---------------------------------------------------------
    property alias cfg_refreshSeconds: refreshSeconds.value

    readonly property var palettes: [
        { name: "Aurora", accent: "#7aa2ff", session: "#52e0a4", allTime: "#f2b134" },
        { name: "Sunset", accent: "#ff8fab", session: "#8ce99a", allTime: "#ffd43b" },
        { name: "Violet", accent: "#9d7bff", session: "#4dd4ac", allTime: "#ffb86b" },
        { name: "Ocean",  accent: "#4dd0e1", session: "#a5d6a7", allTime: "#ffcc80" },
        { name: "Mono",   accent: "#e0e0e0", session: "#bdbdbd", allTime: "#9e9e9e" }
    ]

    function applyPalette(i) {
        const p = palettes[i]
        cfg_accentColor = p.accent
        cfg_sessionColor = p.session
        cfg_allTimeColor = p.allTime
    }

    // A colour row: a chip you can click, the hex value, and an edit field.
    component ColourRow: RowLayout {
        id: row
        property string label
        property string value
        signal picked(string colour)

        QQC2.Label { text: row.label; Layout.preferredWidth: 90 }
        Rectangle {
            width: 42; height: 20; radius: 3
            color: row.value
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.35)
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: dialog.open()
            }
        }
        QQC2.Label { text: row.value; opacity: 0.7 }
        QQC2.TextField {
            text: row.value
            Layout.preferredWidth: 110
            onTextEdited: row.picked(text)
        }

        ColorDialog {
            id: dialog
            title: row.label
            selectedColor: row.value
            onAccepted: row.picked(selectedColor.toString())
        }
    }

    Kirigami.FormLayout {
        anchors.left: parent.left
        anchors.right: parent.right

        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: "Display Options"
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }
        QQC2.CheckBox { id: showBalance; text: "Balance — how much is left (top, biggest)" }
        QQC2.CheckBox { id: showSession; text: "Current sesh — cost until now" }
        QQC2.CheckBox { id: showPeak; text: "Peak window — red at peak, green off-peak" }
        QQC2.CheckBox { id: showContext; text: "Context bar and percentage" }
        QQC2.CheckBox { id: showTokens; text: "Tokens left / context size" }
        QQC2.CheckBox { id: showAllTime; text: "All time — cost, tokens" }
        QQC2.CheckBox { id: showRequests; text: "All-time API requests" }
        QQC2.CheckBox { id: showPercent; text: "Percent of balance used" }

        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: "Sizes"
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }
        RowLayout {
            Kirigami.FormData.label: "Presets:"
            QQC2.Button { text: "Small"; onClicked: page.setSizes(9, 12, 17, 24) }
            QQC2.Button { text: "Medium"; onClicked: page.setSizes(11, 14, 20, 30) }
            QQC2.Button { text: "Large"; onClicked: page.setSizes(13, 16, 24, 36) }
        }
        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: "Text Sizes (pixels)"
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }
        QQC2.SpinBox { id: smallSize; Kirigami.FormData.label: "Labels:"; from: 6; to: 18 }
        QQC2.SpinBox { id: bodySize; Kirigami.FormData.label: "Body:"; from: 8; to: 24 }
        QQC2.SpinBox { id: titleSize; Kirigami.FormData.label: "Title:"; from: 10; to: 30 }
        QQC2.SpinBox { id: bigSize; Kirigami.FormData.label: "Big numbers:"; from: 12; to: 40 }

        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: "Theme"
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }
        QQC2.CheckBox {
            id: useThemeColor
            text: "Follow the Plasma colour scheme (accent, green, amber from the theme)"
        }

        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: "Palette"
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }
        RowLayout {
            Kirigami.FormData.label: "Presets:"
            Repeater {
                model: page.palettes
                delegate: Rectangle {
                    required property var modelData
                    width: 30; height: 22; radius: 4
                    color: modelData.accent
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.35)
                    QQC2.ToolTip.text: modelData.name
                    QQC2.ToolTip.visible: hover.containsMouse
                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.applyPalette(index)
                    }
                }
            }
        }

        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: "Status Colours"
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }
        ColourRow {
            Kirigami.FormData.label: "Accent:"
            label: "Accent"
            value: page.cfg_accentColor
            onPicked: page.cfg_accentColor = colour
        }
        ColourRow {
            Kirigami.FormData.label: "Session:"
            label: "Session"
            value: page.cfg_sessionColor
            onPicked: page.cfg_sessionColor = colour
        }
        ColourRow {
            Kirigami.FormData.label: "All time:"
            label: "All time"
            value: page.cfg_allTimeColor
            onPicked: page.cfg_allTimeColor = colour
        }

        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: "API key"
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }
        QQC2.TextField {
            id: apiKey
            Kirigami.FormData.label: "DeepSeek key:"
            text: page.cfg_apiKey
            echoMode: TextInput.Password
            placeholderText: "sk-… (blank = copied balance)"
            onTextEdited: page.cfg_apiKey = text
        }
        QQC2.Label {
            text: "Used only for GET /user/balance, which costs nothing. Stored in this widget's config, never sent anywhere else. Env DEEPSEEK_API_KEY and ~/.dsh/secrets/deepseek.key also work."
            wrapMode: Text.Wrap
            opacity: 0.65
        }

        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: "Update"
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }
        QQC2.SpinBox {
            id: refreshSeconds
            Kirigami.FormData.label: "Interval (seconds):"
            from: 5; to: 600; stepSize: 5
        }
    }
}
