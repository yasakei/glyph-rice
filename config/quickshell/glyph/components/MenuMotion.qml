import QtQuick

// Keep menu geometry rigid: position animations handle the reveal.
Scale {
    property bool opened: false
    property real progress: opened ? 1 : 0
    xScale: 1
    yScale: 1
}
