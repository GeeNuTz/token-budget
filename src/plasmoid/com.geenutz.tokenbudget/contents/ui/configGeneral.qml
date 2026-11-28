import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore

Kirigami.ScrollablePage {
    id: page
    property alias cfg_showContext: showContext.checked
    property alias cfg_showTokens: showTokens.checked
    property alias cfg_showSession: showSession.checked
    property alias cfg_showAllTime: showAllTime.checked
    property alias cfg_showRequests: showRequests.checked
    property alias cfg_showBalance: showBalance.checked
    property alias cfg_showPeak: showPeak.checked

    property alias cfg_titleSize: titleSize.value
    property alias cfg_bodySize: bodySize.value
    property alias cfg_smallSize: smallSize.value
    property alias cfg_refreshSeconds: refreshSeconds.value

    Kirigami.FormLayout {
        anchors.left: parent.left
        anchors.right: parent.right

        QQC2.CheckBox { id: showContext; text: "Context bar and percentage" }
        QQC2.CheckBox { id: showTokens; text: "Tokens left / context size" }
        QQC2.CheckBox { id: showSession; text: "This session (cost, hit / miss)" }
        QQC2.CheckBox { id: showAllTime; text: "All time (cost, tokens)" }
        QQC2.CheckBox { id: showRequests; text: "All-time API requests" }
        QQC2.CheckBox { id: showBalance; text: "Balance" }
        QQC2.CheckBox { id: showPeak; text: "Peak / off-peak price status" }

        Kirigami.Separator { Kirigami.FormData.isSection: true }

        QQC2.SpinBox {
            id: titleSize
            Kirigami.FormData.label: "Title size:"
            from: 10; to: 28; stepSize: 1
        }
        QQC2.SpinBox {
            id: bodySize
            Kirigami.FormData.label: "Value size:"
            from: 9; to: 24; stepSize: 1
        }
        QQC2.SpinBox {
            id: smallSize
            Kirigami.FormData.label: "Label size:"
            from: 7; to: 18; stepSize: 1
        }
        QQC2.SpinBox {
            id: refreshSeconds
            Kirigami.FormData.label: "Refresh every (s):"
            from: 5; to: 600; stepSize: 5
        }
    }
}
