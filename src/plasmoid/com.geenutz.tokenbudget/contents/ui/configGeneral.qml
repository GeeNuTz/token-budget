import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami

// Settings for DSH Usage, laid out like a desktop preferences window: a section
// list on the left, one page per section on the right, labels right-aligned in a
// form, colour rows with swatch + hex, and a Restore Defaults button.
Item {
    id: page

    readonly property string version: "1.5.5"
    property int tab: 0

    // ---- values the widget reads (aliases keep KConfig working) ------------
    property alias cfg_theme: themeBox.currentText
    property alias cfg_showBalance: showBalance.checked
    property alias cfg_showContext: showContext.checked
    property alias cfg_showTokens: showTokens.checked
    property alias cfg_showSession: showSession.checked
    property alias cfg_showAllTime: showAllTime.checked
    property alias cfg_showRequests: showRequests.checked
    property alias cfg_showPeak: showPeak.checked
    property alias cfg_showPercent: showPercent.checked

    property alias cfg_smallSize: smallSize.value
    property alias cfg_bodySize: bodySize.value
    property alias cfg_titleSize: titleSize.value
    property alias cfg_bigSize: bigSize.value

    property string cfg_accentColor: "#7aa2ff"
    property string cfg_sessionColor: "#52e0a4"
    property string cfg_allTimeColor: "#f2b134"
    property alias cfg_useThemeColor: useThemeColor.checked
    property alias cfg_apiKey: apiKey.text
    property alias cfg_refreshSeconds: refreshSeconds.value

    readonly property var palettes: [
        { name: "Aurora", accent: "#7aa2ff", session: "#52e0a4", allTime: "#f2b134" },
        { name: "Sunset", accent: "#ff8fab", session: "#8ce99a", allTime: "#ffd43b" },
        { name: "Violet", accent: "#9d7bff", session: "#4dd4ac", allTime: "#ffb86b" },
        { name: "Ocean",  accent: "#4dd0e1", session: "#a5d6a7", allTime: "#ffcc80" },
        { name: "Mono",   accent: "#e0e0e0", session: "#bdbdbd", allTime: "#9e9e9e" }
    ]

    function setSizes(small, body, title, big) {
        smallSize.value = small
        bodySize.value = body
        titleSize.value = title
        bigSize.value = big
    }

    function applyPalette(i) {
        const p = palettes[i]
        cfg_accentColor = p.accent
        cfg_sessionColor = p.session
        cfg_allTimeColor = p.allTime
    }

    function restoreDefaults() {
        showBalance.checked = true; showSession.checked = true; showPeak.checked = true
        showContext.checked = true; showTokens.checked = true; showAllTime.checked = true
        showRequests.checked = true; showPercent.checked = true
        setSizes(11, 14, 20, 30)
        themeBox.currentIndex = 0
        useThemeColor.checked = false
        cfg_accentColor = "#7aa2ff"; cfg_sessionColor = "#52e0a4"; cfg_allTimeColor = "#f2b134"
        refreshSeconds.value = 30
    }

    // ---- building blocks ---------------------------------------------------
    component Section: ColumnLayout {
        id: sec
        property string title
        Layout.fillWidth: true
        Layout.topMargin: 6
        spacing: 4
        QQC2.Label {
            text: sec.title
            font.bold: true
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            horizontalAlignment: Text.AlignHCenter
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Kirigami.Theme.disabledTextColor
            opacity: 0.25
        }
    }

    component ColourRow: RowLayout {
        id: crow
        property string label
        property string value
        signal picked(string colour)

        QQC2.Label { text: crow.label; Layout.preferredWidth: 90; horizontalAlignment: Text.AlignRight }
        Rectangle {
            width: 46; height: 20; radius: 3
            color: crow.value
            border.width: 1
            border.color: Kirigami.Theme.disabledTextColor
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: picker.open()
            }
            ColorDialog {
                id: picker
                title: crow.label
                selectedColor: crow.value
                onAccepted: crow.picked(selectedColor.toString())
            }
        }
        QQC2.Label { text: crow.value; opacity: 0.7; font.family: "monospace" }
        Item { Layout.fillWidth: true }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // ---- left: sections ----
        Rectangle {
            Layout.preferredWidth: 168
            Layout.fillHeight: true
            color: Kirigami.Theme.alternateBackgroundColor

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 6
                spacing: 2
                Repeater {
                    model: ["General", "Colours", "About"]
                    delegate: QQC2.Button {
                        required property int index
                        required property string modelData
                        Layout.fillWidth: true
                        text: modelData
                        checkable: true
                        checked: page.tab === index
                        flat: true
                        onClicked: page.tab = index
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }

        // ---- right: the selected page ----
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            StackLayout {
                currentIndex: page.tab
                width: parent.width

                // ================= General =================
                ColumnLayout {
                    spacing: 10
                    Layout.margins: 14

                    Section { title: "Display Options" }
                    Kirigami.FormLayout {
                        Layout.fillWidth: true
                        QQC2.CheckBox { id: showBalance; Kirigami.FormData.label: "Balance:"; text: "how much is left (top, biggest)" }
                        QQC2.CheckBox { id: showSession; Kirigami.FormData.label: "Current sesh:"; text: "cost until now" }
                        QQC2.CheckBox { id: showPeak; Kirigami.FormData.label: "Peak window:"; text: "red at peak, green off-peak" }
                        QQC2.CheckBox { id: showContext; Kirigami.FormData.label: "Context:"; text: "bar and percentage" }
                        QQC2.CheckBox { id: showTokens; Kirigami.FormData.label: "Tokens:"; text: "left / context size" }
                        QQC2.CheckBox { id: showAllTime; Kirigami.FormData.label: "All time:"; text: "cost and tokens" }
                        QQC2.CheckBox { id: showRequests; Kirigami.FormData.label: "Requests:"; text: "all-time API requests" }
                        QQC2.CheckBox { id: showPercent; Kirigami.FormData.label: "Percent:"; text: "of balance used" }
                    }

                    Section { title: "Text Sizes (pixels)" }
                    Kirigami.FormLayout {
                        Layout.fillWidth: true
                        RowLayout {
                            Kirigami.FormData.label: "Presets:"
                            QQC2.Button { text: "Small"; onClicked: page.setSizes(9, 12, 17, 24) }
                            QQC2.Button { text: "Medium"; onClicked: page.setSizes(11, 14, 20, 30) }
                            QQC2.Button { text: "Large"; onClicked: page.setSizes(13, 16, 24, 36) }
                        }
                        QQC2.SpinBox { id: smallSize; Kirigami.FormData.label: "Labels:"; from: 6; to: 18 }
                        QQC2.SpinBox { id: bodySize; Kirigami.FormData.label: "Body:"; from: 8; to: 24 }
                        QQC2.SpinBox { id: titleSize; Kirigami.FormData.label: "Title:"; from: 10; to: 30 }
                        QQC2.SpinBox { id: bigSize; Kirigami.FormData.label: "Big numbers:"; from: 12; to: 40 }
                    }

                    Section { title: "Update" }
                    Kirigami.FormLayout {
                        Layout.fillWidth: true
                        QQC2.SpinBox {
                            id: refreshSeconds
                            Kirigami.FormData.label: "Interval (seconds):"
                            from: 5; to: 600; stepSize: 5
                        }
                    }

                    QQC2.Button {
                        text: "Restore Defaults"
                        icon.name: "edit-reset"
                        onClicked: page.restoreDefaults()
                    }
                    Item { Layout.fillHeight: true }
                }

                // ================= Colours =================
                ColumnLayout {
                    spacing: 10
                    Layout.margins: 14

                    Section { title: "Theme" }
                    Kirigami.FormLayout {
                        Layout.fillWidth: true
                        QQC2.ComboBox {
                            id: themeBox
                            Kirigami.FormData.label: "Palette:"
                            model: ["dark", "light", "aetheris", "comfy", "sapphire", "custom"]
                        }
                        QQC2.CheckBox {
                            id: useThemeColor
                            Kirigami.FormData.label: "Plasma theme:"
                            text: "use the Plasma colour scheme instead"
                        }
                    }

                    Section { title: "Presets" }
                    RowLayout {
                        spacing: 8
                        Repeater {
                            model: page.palettes
                            delegate: Rectangle {
                                required property var modelData
                                width: 34; height: 24; radius: 4
                                color: modelData.accent
                                border.width: 1
                                border.color: Kirigami.Theme.disabledTextColor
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
                        Item { Layout.fillWidth: true }
                    }

                    Section { title: "Status Colours" }
                    ColumnLayout {
                        ColourRow { label: "Accent"; value: page.cfg_accentColor; onPicked: page.cfg_accentColor = colour }
                        ColourRow { label: "Session"; value: page.cfg_sessionColor; onPicked: page.cfg_sessionColor = colour }
                        ColourRow { label: "All time"; value: page.cfg_allTimeColor; onPicked: page.cfg_allTimeColor = colour }
                    }
                    Item { Layout.fillHeight: true }
                }

                // ================= About =================
                ColumnLayout {
                    spacing: 10
                    Layout.margins: 14

                    Section { title: "DeepSeek API" }
                    Kirigami.FormLayout {
                        Layout.fillWidth: true
                        QQC2.TextField {
                            id: apiKey
                            Kirigami.FormData.label: "API key:"
                            echoMode: TextInput.Password
                            placeholderText: "sk-… (blank = last reading)"
                            onTextEdited: page.cfg_apiKey = text
                        }
                    }
                    QQC2.Label {
                        text: "Used only for GET /user/balance, which costs nothing. Stored in this widget's config. " +
                              "DEEPSEEK_API_KEY and ~/.dsh/secrets/deepseek.key also work."
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                        opacity: 0.7
                    }

                    Section { title: "About" }
                    Kirigami.FormLayout {
                        Layout.fillWidth: true
                        QQC2.Label { Kirigami.FormData.label: "Widget:"; text: "Token Budget " + page.version }
                        QQC2.Label { Kirigami.FormData.label: "Reads:"; text: "~/.dsh/sessions (zstd JSONL)" }
                        QQC2.Label { Kirigami.FormData.label: "Refresh:"; text: "widget " + refreshSeconds.value + " s · systemd timer 60 s" }
                    }
                    Item { Layout.fillHeight: true }
                }
            }
        }
    }
}
