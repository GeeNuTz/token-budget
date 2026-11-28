import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.ScrollablePage {
    id: page

    // ---- what to show ---------------------------------------------------
    property alias cfg_showBalance: showBalance.checked
    property alias cfg_showContext: showContext.checked
    property alias cfg_showTokens: showTokens.checked
    property alias cfg_showSession: showSession.checked
    property alias cfg_showAllTime: showAllTime.checked
    property alias cfg_showRequests: showRequests.checked
    property alias cfg_showPeak: showPeak.checked
    property alias cfg_showPercent: showPercent.checked

    // ---- sizes ----------------------------------------------------------
    property alias cfg_smallSize: smallSize.value
    property alias cfg_bodySize: bodySize.value
    property alias cfg_titleSize: titleSize.value
    property alias cfg_bigSize: bigSize.value

    // ---- colours (hex strings, edited with the swatches below) -----------
    property string cfg_accentColor: "#7aa2ff"
    property string cfg_sessionColor: "#52e0a4"
    property string cfg_allTimeColor: "#f2b134"

    property alias cfg_refreshSeconds: refreshSeconds.value

    function presetColors(index) {
        const palettes = [
            { accent: "#7aa2ff", session: "#52e0a4", allTime: "#f2b134" }, // aurora
            { accent: "#ff8fab", session: "#8ce99a", allTime: "#ffd43b" }, // sunset
            { accent: "#9d7bff", session: "#4dd4ac", allTime: "#ffb86b" }, // violet
            { accent: "#4dd0e1", session: "#a5d6a7", allTime: "#ffcc80" }, // ocean
            { accent: "#e0e0e0", session: "#bdbdbd", allTime: "#9e9e9e" }  // mono
        ]
        return palettes[index] || palettes[0]
    }

    Kirigami.FormLayout {
        anchors.left: parent.left
        anchors.right: parent.right

        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: "Show"
            font.bold: true
        }
        QQC2.CheckBox { id: showBalance; text: "Balance (top, largest number)" }
        QQC2.CheckBox { id: showContext; text: "Context bar and percentage" }
        QQC2.CheckBox { id: showTokens; text: "Tokens left / context size" }
        QQC2.CheckBox { id: showSession; text: "This session (cost, hit / miss)" }
        QQC2.CheckBox { id: showAllTime; text: "All time (cost, tokens)" }
        QQC2.CheckBox { id: showRequests; text: "All-time API requests" }
        QQC2.CheckBox { id: showPeak; text: "Peak / off-peak price window" }
        QQC2.CheckBox { id: showPercent; text: "Percent of balance used" }

        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: "Text sizes (pixels)"
            font.bold: true
        }
        QQC2.SpinBox { id: smallSize; Kirigami.FormData.label: "Labels:"; from: 6; to: 18 }
        QQC2.SpinBox { id: bodySize; Kirigami.FormData.label: "Body:"; from: 8; to: 24 }
        QQC2.SpinBox { id: titleSize; Kirigami.FormData.label: "Title:"; from: 10; to: 30 }
        QQC2.SpinBox { id: bigSize; Kirigami.FormData.label: "Big numbers:"; from: 12; to: 40 }

        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: "Colours"
            font.bold: true
        }

        RowLayout {
            Kirigami.FormData.label: "Palette:"
            Repeater {
                model: 5
                delegate: Rectangle {
                    required property int index
                    width: 26; height: 26; radius: 13
                    color: page.presetColors(index).accent
                    border.width: 2
                    border.color: Kirigami.Theme.highlightColor
                    QQC2.ToolTip.text: ["aurora", "sunset", "violet", "ocean", "mono"][index]
                    QQC2.ToolTip.visible: mouse.containsMouse
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            const p = page.presetColors(index)
                            page.cfg_accentColor = p.accent
                            page.cfg_sessionColor = p.session
                            page.cfg_allTimeColor = p.allTime
                        }
                    }
                }
            }
        }

        QQC2.TextField {
            Kirigami.FormData.label: "Accent:"
            text: page.cfg_accentColor
            onTextEdited: page.cfg_accentColor = text
            placeholderText: "#7aa2ff"
        }
        QQC2.TextField {
            Kirigami.FormData.label: "Session:"
            text: page.cfg_sessionColor
            onTextEdited: page.cfg_sessionColor = text
            placeholderText: "#52e0a4"
        }
        QQC2.TextField {
            Kirigami.FormData.label: "All time:"
            text: page.cfg_allTimeColor
            onTextEdited: page.cfg_allTimeColor = text
            placeholderText: "#f2b134"
        }

        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: "Refresh"
            font.bold: true
        }
        QQC2.SpinBox {
            id: refreshSeconds
            Kirigami.FormData.label: "Every (s):"
            from: 5; to: 600; stepSize: 5
        }
    }
}
