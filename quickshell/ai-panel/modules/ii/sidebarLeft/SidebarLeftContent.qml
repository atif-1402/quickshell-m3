import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    required property var scopeRoot
    property int sidebarPadding: 10
    anchors.fill: parent

    function focusActiveItem() {
        aiChatItem.forceActiveFocus()
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: sidebarPadding
        radius: Appearance.rounding.normal
        color: Appearance.colors.colLayer1

        AiChat {
            id: aiChatItem
            anchors.fill: parent
            anchors.margins: 4
        }
    }
}
