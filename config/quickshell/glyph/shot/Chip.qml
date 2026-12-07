import QtQuick
import qs

Rectangle {
    id: chip
    property alias text: label.text
    property bool captureStyle: false
    property bool on: false
    signal clicked()

    width: label.implicitWidth + 28
    height: captureStyle ? 38 : 44
    radius: captureStyle ? height / 2 : 13
    color: on ? Theme.fg : hover.hovered && enabled ? Theme.s2 : "transparent"
    border { width: activeFocus ? 2 : 0; color: Theme.grey }
    opacity: enabled ? 1 : 0.45
    activeFocusOnTab: enabled
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: if (enabled) clicked()
    Keys.onSpacePressed: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()

    Text {
        id: label
        anchors.centerIn: parent
        font {
            family: chip.captureStyle ? Theme.mono : Theme.ui
            pixelSize: chip.captureStyle ? 14 : 19
            weight: Font.DemiBold
            letterSpacing: chip.captureStyle ? 0.8 : 0
            capitalization: chip.captureStyle ? Font.AllUppercase : Font.MixedCase
        }
        color: chip.on ? Theme.ink : Theme.fg
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: chip.clicked() }
}
