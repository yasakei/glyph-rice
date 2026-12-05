import QtQuick
import Quickshell
import qs

// Vapourglass: animated wallpaper flow over the compositor backdrop blur.
Rectangle {
    id: root
    color: Theme.glass && root.refract ? "transparent" : Theme.menuSurface
    property bool refract: false
    property point screenOrigin: Qt.point(0, 0)
    readonly property var monitor: Quickshell.screens.find(s => {
        const p = root.mapToGlobal(root.width / 2, root.height / 2);
        return p.x >= s.x && p.x < s.x + s.width && p.y >= s.y && p.y < s.y + s.height;
    }) ?? Quickshell.screens[0]
    function locate() {
        const p = mapToGlobal(0, 0);
        screenOrigin = Qt.point(p.x - (monitor?.x ?? 0), p.y - (monitor?.y ?? 0));
    }
    Timer { interval: 100; running: Theme.glass && root.refract && root.visible; repeat: true; triggeredOnStart: true; onTriggered: root.locate() }
    Image {
        id: wallpaper
        source: Theme.glass && root.refract ? Theme.wallSrc(Theme.state.wall) : ""
        opacity: 0
        asynchronous: true
    }
    ShaderEffect {
        anchors.fill: parent
        visible: Theme.glass && root.refract
        z: -1
        readonly property var source: wallpaper
        readonly property size size: Qt.size(width, height)
        readonly property size viewport: Qt.size(root.monitor?.width ?? 1920, root.monitor?.height ?? 1080)
        readonly property point offset: root.screenOrigin
        readonly property real scaleFactor: Theme.s
        readonly property real cornerRadius: root.radius
        readonly property real hasImage: wallpaper.status === Image.Ready ? 1 : 0
        readonly property size crop: {
            const a = wallpaper.implicitWidth / Math.max(1, wallpaper.implicitHeight);
            const b = viewport.width / Math.max(1, viewport.height);
            return a > b ? Qt.size(b / a, 1) : Qt.size(1, a / b);
        }
        readonly property real phase: Theme.vaporPhase
        readonly property real lightMode: Theme.light ? 1 : 0
        fragmentShader: Qt.resolvedUrl("shaders/vapor-texture.frag.qsb")
    }
    ShaderEffect {
        anchors.fill: parent
        visible: Theme.glass && !root.refract
        readonly property size size: Qt.size(width, height)
        readonly property real cornerRadius: root.radius
        readonly property real lightMode: Theme.materialMode(root) ? 1 : 0
        fragmentShader: Qt.resolvedUrl("shaders/glass-grain.frag.qsb")
    }

}
