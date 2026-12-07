import QtQuick
import qs

Item {
    id: root

    required property string layoutKey
    required property real defaultX
    required property real defaultY
    width: childrenRect.width
    height: childrenRect.height

    readonly property real maxX: Math.max(0, parent.width - width)
    readonly property real minX: Math.min(78, maxX) // keep items clear of the bar
    readonly property real maxY: Math.max(0, parent.height - height)
    readonly property var saved: Theme.state.homePositions[layoutKey]
    readonly property real restingX: saved ? minX + saved.x * (maxX - minX) : defaultX
    readonly property real restingY: saved ? saved.y * maxY : defaultY
    property point offset
    property point start
    function clamp(value, low, high) { return Math.max(low, Math.min(value, high)); }
    function dragX() { return clamp(start.x + offset.x, minX, maxX); }
    function dragY() { return clamp(start.y + offset.y, 0, maxY); }

    x: drag.active ? dragX() : clamp(restingX, minX, maxX)
    y: drag.active ? dragY() : clamp(restingY, 0, maxY)
    z: drag.active ? 1 : 0

    DragHandler {
        id: drag
        target: null
        enabled: !Theme.state.homeLayoutLocked
        cursorShape: active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onActiveTranslationChanged: if (active) root.offset = Qt.point(activeTranslation.x / Theme.s, activeTranslation.y / Theme.s)
        onActiveChanged: {
            if (active) {
                root.offset = Qt.point(0, 0);
                root.start = Qt.point(root.clamp(root.restingX, root.minX, root.maxX), root.clamp(root.restingY, 0, root.maxY));
            } else if (enabled) {
                const positions = Object.assign({}, Theme.state.homePositions);
                positions[root.layoutKey] = {
                    x: (root.dragX() - root.minX) / Math.max(1, root.maxX - root.minX),
                    y: root.dragY() / Math.max(1, root.maxY)
                };
                Theme.state.homePositions = positions;
            }
        }
    }
}
