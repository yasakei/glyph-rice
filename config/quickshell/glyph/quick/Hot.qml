import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

// Dwell on the configured bottom-right corner or right-edge strip to open Quick Settings.
PanelWindow {
    id: root

    signal triggered

    visible: Theme.state.quickHover
    anchors { right: true; bottom: true }
    implicitWidth: Theme.quickHotWidth
    implicitHeight: Theme.quickHotHeight(screen.height)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "glyph-hot"

    HoverHandler { id: hov; onHoveredChanged: hovered ? dwell.restart() : dwell.stop() }
    Timer { id: dwell; interval: 150; onTriggered: if (root.visible && hov.hovered && Theme.canHover()) root.triggered() }
}
