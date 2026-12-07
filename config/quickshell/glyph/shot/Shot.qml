import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.components

// Freeze the focused output before showing the capture controls.
Scope {
    id: root

    readonly property var modes: ["Area", "Window", "Full screen", "Record"]
    readonly property var delays: [0, 3, 10]
    readonly property string run: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"

    property int mode: 0
    property int delay: 0
    property bool zoom: true
    property bool copied: false
    property string frozen: ""
    property var scr: null
    // everything below is in layout pixels (Stage); logical = x Theme.s, frame = x k
    property var wins: []       // windows of the current ws: { x, y, w, h }
    property rect drag: Qt.rect(0, 0, 0, 0) // w = 0 -- nothing selected
    property real mx: 0
    property real my: 0
    readonly property var hover: wins.find(w => mx >= w.x && mx < w.x + w.w && my >= w.y && my < w.y + w.h) ?? null
    readonly property rect sel: mode === 2 ? Qt.rect(0, 0, stage.width, stage.height)
        : mode === 1 ? (hover ? Qt.rect(hover.x, hover.y, hover.w, hover.h) : Qt.rect(0, 0, 0, 0))
        : drag
    readonly property real k: frozenImg.sourceSize.width / Math.max(1, stage.width)

    // last shot: for the flash and the card
    property string shot: ""
    property string shotWhat: ""
    property string shotDims: ""
    property rect shotRect
    property bool shotRec: false

    function open() {
        if (aim.visible || freeze.running || take.running) return;
        fx.stop();
        fired.visible = false;
        const mon = Hyprland.focusedMonitor;
        scr = Quickshell.screens.find(s => s.name === mon?.name) ?? Quickshell.screens[0];
        Hyprland.refreshToplevels();
        if (!scr) return;
        freeze.exec(["sh", "-c", `f=$(mktemp "$1/glyph-frozen-XXXXXXXX.ppm") || exit 1
            if grim -t ppm -o "$2" "$f"; then
                printf '%s' "$f"
            else rm -f -- "$f"; exit 1; fi`, "sh", run, scr.name]);
    }
    function close() { aim.shown = false; }
    function releaseFrame() {
        if (!frozen || aim.visible || take.running) return;
        picker.unloadImage(frozenImg.source);
        Quickshell.execDetached(["rm", "-f", "--", frozen]);
        frozen = "";
    }

    function fire() {
        if (!aim.shown || frozenImg.status !== Image.Ready || take.running) return;
        const source = mode === 3 && !drag.width ? Qt.rect(0, 0, stage.width, stage.height) : sel;
        const left = Math.max(0, source.x), top = Math.max(0, source.y);
        const r = Qt.rect(left, top, Math.min(stage.width, source.x + source.width) - left,
                          Math.min(stage.height, source.y + source.height) - top);
        if (r.width <= 2 || r.height <= 2) return;
        const full = r.width === stage.width && r.height === stage.height;
        const s = Theme.s, w = Math.round(r.width * s), h = Math.round(r.height * s);
        const x = Math.round(scr.x + r.x * s), y = Math.round(scr.y + r.y * s);
        shotRect = r;
        shotRec = mode === 3;
        shotWhat = `${modes[mode]} · ${Qt.formatTime(new Date(), "hh:mm")}`;
        shotDims = `${w}×${h}`;
        // the overlay dims immediately, without animation: recording and timed snapshot run from the live screen
        aim.snap = true;
        aim.shown = false;
        if (shotRec) {
            const g = full ? `-w ${scr.name}` : `-w region -region ${w}x${h}+${x}+${y}`;
            Quickshell.execDetached(["sh", "-c", `sleep ${delays[delay]}; notify-send -a "shot · rec" "Recording." "ctrl+alt+r -- stop"; `
                + `gpu-screen-recorder ${g} ${Sys.recArgs()} -o "$(xdg-user-dir VIDEOS)/rec-$(date +%F_%H-%M-%S).mp4"`]);
            return fx.restart();
        }
        // without a timer we cut the frozen frame -- what you saw is what you shot; with a timer we capture the live screen
        // vips, unlike magick, fails on a frame border one pixel past the edge -- fractional scale, so we clamp
        const cx = Math.round(r.x * k), cy = Math.round(r.y * k);
        const crop = `${cx} ${cy} ${Math.min(Math.round(r.width * k), frozenImg.sourceSize.width - cx)} ${Math.min(Math.round(r.height * k), frozenImg.sourceSize.height - cy)}`;
        take.exec(["sh", "-c", `d="$(xdg-user-dir PICTURES)/shots"; mkdir -p "$d" || exit 1
            f=$(mktemp "$d/shot-$(date +%F_%H-%M-%S)-XXXXXX.png") || exit 1
            if [ "$1" = 0 ]; then vips crop "$4" "$f[compression=1]" $2; else sleep "$1" && grim -g "$3" "$f"; fi || { rm -f -- "$f"; exit 1; }
            printf '%s' "$f"
            wl-copy -t image/png < "$f" >/dev/null 2>&1 || exit 2`,
            "sh", String(delays[delay]), crop, `${x},${y} ${w}x${h}`, frozen]);
    }

    Process {
        id: freeze
        onExited: code => { if (code !== 0) root.report("Could not capture this screen"); }
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim()) return;
                root.frozen = text; // only now: the file is fully written
                root.mode = 0;
                root.delay = 0;
                root.drag = Qt.rect(0, 0, 0, 0);
                const s = Theme.s;
                root.wins = Hyprland.toplevels.values
                    .filter(t => t.workspace?.id === Hyprland.focusedMonitor?.activeWorkspace?.id && t.lastIpcObject?.size)
                    .sort((a, b) => (b.lastIpcObject.floating ?? false) - (a.lastIpcObject.floating ?? false)) // floating on top
                    .map(t => ({ x: (t.lastIpcObject.at[0] - root.scr.x) / s, y: (t.lastIpcObject.at[1] - root.scr.y) / s,
                                 w: t.lastIpcObject.size[0] / s, h: t.lastIpcObject.size[1] / s }));
                aim.snap = false;
                aim.shown = true;
                stage.forceActiveFocus();
            }
        }
    }
    Process {
        id: take
        stdout: StdioCollector { id: result; waitForEnd: true }
        onExited: code => {
            Qt.callLater(root.releaseFrame);
            if ((code !== 0 && code !== 2) || !result.text) {
                root.report("Could not save the screenshot");
                return;
            }
            root.shot = result.text;
            root.copied = code === 0;
            fx.restart();
        }
    }

    function report(message) { Quickshell.execDetached(["notify-send", "-a", "Screenshot", message]); }

    Editor { id: editor }

    // ============ crosshair ============
    PanelWindow {
        id: aim

        // t: 0 -> 1 over Theme.t. The frame opens immediately (it already matches the screen), dims entirely; snap -- without animation
        property bool shown: false
        property bool snap: false
        property real t: shown ? 1 : 0
        Behavior on t { enabled: !aim.snap; NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

        screen: root.scr
        visible: t > 0
        onVisibleChanged: if (!visible) Qt.callLater(root.releaseFrame)
        anchors { left: true; right: true; top: true; bottom: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "glyph-shot"

        Stage {
            id: stage
            opacity: aim.shown ? 1 : aim.t
            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) root.close();
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.fire();
                else if (e.key === Qt.Key_Space) root.mode = 1;
                else if (e.key === Qt.Key_Tab) root.mode = (root.mode + 1) % 4;
                else if (e.key === Qt.Key_Backtab) root.mode = (root.mode + 3) % 4;
                else if (e.key === Qt.Key_M) root.zoom = !root.zoom;
                else if (e.key === Qt.Key_T) root.delay = (root.delay + 1) % 3;
                else return;
                e.accepted = true;
            }

            Image {
                id: frozenImg
                anchors.fill: parent
                source: root.frozen ? "file://" + root.frozen : "" // cache shared with the magnifier and eyedropper: the frame is decoded once, not three times
            }

            // everything outside the frame dims; while there is no frame -- dims slightly
            Item {
                anchors.fill: parent
                opacity: aim.t
                readonly property color c: Theme.fade(Theme.bg, root.sel.width ? 0.66 : 0.32)
                readonly property rect r: root.sel.width ? root.sel : Qt.rect(0, 0, 0, 0)
                Rectangle { width: parent.width; height: parent.r.y; color: parent.c }
                Rectangle { y: parent.r.y + parent.r.height; width: parent.width; height: parent.height - y; color: parent.c }
                Rectangle { y: parent.r.y; width: parent.r.x; height: parent.r.height; color: parent.c }
                Rectangle { x: parent.r.x + parent.r.width; y: parent.r.y; width: parent.width - x; height: parent.r.height; color: parent.c }
            }

            Item {
                anchors.fill: parent
                visible: selection.containsMouse && root.mode !== 2
                opacity: 0.5 * aim.t
                Dots { y: Math.round(root.my) - 4; width: parent.width; height: 8 }
                Dots { x: Math.round(root.mx) - 4; width: 8; height: parent.height }
            }

            Item {
                id: vf
                visible: root.sel.width > 0
                opacity: aim.t
                x: root.sel.x
                y: root.sel.y
                width: root.sel.width
                height: root.sel.height

                Rectangle { anchors.fill: parent; color: "transparent"; border { width: 1; color: Theme.fg } }
                Repeater {
                    model: 2
                    Item {
                        required property int index
                        anchors.fill: parent
                        visible: vf.width > 90 && vf.height > 90 && root.mode !== 2
                        opacity: 0.32
                        Dots { x: parent.width * (index + 1) / 3 - 4; width: 8; height: parent.height }
                        Dots { y: parent.height * (index + 1) / 3 - 4; width: parent.width; height: 8 }
                    }
                }
                Repeater {
                    model: 4
                    Rectangle {
                        required property int index
                        x: (index % 2 ? vf.width : 0) - 6
                        y: (index > 1 ? vf.height : 0) - 6
                        width: 12
                        height: 12
                        radius: 6
                        color: Theme.fg
                    }
                }

                Pill {
                    visible: root.mode !== 2 && vf.width > 0 && vf.height > 0
                    height: 44
                    pad: 16
                    spacing: 8
                    x: Math.max(-vf.x, Math.min(vf.width - width, stage.width - vf.x - width))
                    y: vf.y > height + 8 ? -height - 8 : 8
                    Num {
                        anchors.verticalCenter: parent.verticalCenter
                        text: `${Math.round(vf.width * root.k)} × ${Math.round(vf.height * root.k)}`
                        font.pixelSize: 32
                    }
                    Lb { anchors.verticalCenter: parent.verticalCenter; text: "px"; color: Theme.grey }
                }
            }

            // magnifier: pixels under the cursor x12, each -- a dot (Dm with a one-pixel step), coordinates and color below
            Item {
                id: loupe
                visible: selection.containsMouse && root.zoom && (root.mode === 0 || root.mode === 3)
                readonly property int px: Math.floor(root.mx * root.k)
                readonly property int py: Math.floor(root.my * root.k)
                readonly property int zoom: 12
                opacity: aim.t
                x: root.mx + 24 + width > stage.width ? root.mx - 24 - width : root.mx + 24
                y: root.my + 24 + height > stage.height ? root.my - 24 - height : root.my + 24
                width: 180
                height: 240

                // pixel color: read from a 1x1 canvas hidden under the magnifier
                Canvas {
                    id: picker
                    property string hex: "#000000"
                    x: 90
                    y: 90
                    width: 1
                    height: 1
                    onImageLoaded: requestPaint()
                    onPaint: {
                        const g = getContext("2d"), src = frozenImg.source.toString();
                        if (!src) return;
                        if (!isImageLoaded(src)) return loadImage(src);
                        g.drawImage(src, loupe.px, loupe.py, 1, 1, 0, 0, 1, 1);
                        const d = g.getImageData(0, 0, 1, 1).data;
                        hex = "#" + [d[0], d[1], d[2]].map(v => v.toString(16).padStart(2, "0")).join("").toUpperCase();
                    }
                    Connections { target: loupe; function onPxChanged() { if (loupe.visible) picker.requestPaint(); } function onPyChanged() { if (loupe.visible) picker.requestPaint(); } }
                }

                Rectangle { x: 6; y: 6; width: 168; height: 168; radius: 84; color: Theme.bg }
                // 13 x 13 pixels; the dot grid matches the pixels: center -- middle of the 7th cell
                Item {
                    x: 12
                    y: 12
                    width: 13 * loupe.zoom
                    height: 13 * loupe.zoom
                    layer.enabled: true
                    layer.effect: Dm { step: loupe.zoom; circle: true }
                    Image {
                        source: frozenImg.source
                        smooth: false
                        width: frozenImg.sourceSize.width * loupe.zoom
                        height: frozenImg.sourceSize.height * loupe.zoom
                        x: (6 - loupe.px) * loupe.zoom
                        y: (6 - loupe.py) * loupe.zoom
                    }
                }
                Rectangle { x: 80; y: 80; width: 20; height: 20; radius: 10; color: "transparent"; border { width: 1.5; color: Theme.fg } }
                Ring { width: 180; height: 180; n: 48; dot: 3 }

                Pill {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                    height: 44
                    pad: 18
                    spacing: 12
                    Num { anchors.verticalCenter: parent.verticalCenter; text: `${Math.round(root.mx * Theme.s)} · ${Math.round(root.my * Theme.s)}`; font.pixelSize: 26 }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: 6; color: picker.hex; border { width: 1; color: Theme.s3 } }
                    Lb { anchors.verticalCenter: parent.verticalCenter; text: picker.hex; px: 11 }
                }
            }

            MouseArea {
                id: selection
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.CrossCursor
                property point from
                function updateArea(x, y) {
                    root.drag = Qt.rect(Math.min(from.x, x), Math.min(from.y, y), Math.abs(x - from.x), Math.abs(y - from.y));
                }
                onPositionChanged: e => {
                    root.mx = e.x;
                    root.my = e.y;
                    if (pressedButtons & Qt.LeftButton && (root.mode === 0 || root.mode === 3)) updateArea(e.x, e.y);
                }
                onPressed: e => {
                    if (e.button === Qt.RightButton) { root.close(); return; }
                    root.mx = e.x;
                    root.my = e.y;
                    from = Qt.point(e.x, e.y);
                    if (root.mode === 0 || root.mode === 3) updateArea(e.x, e.y);
                }
                onReleased: e => {
                    if (e.button !== Qt.LeftButton) return;
                    if (root.mode === 0 || root.mode === 3) updateArea(e.x, e.y);
                    if (root.mode !== 3) root.fire();
                }
            }

            Column {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 36 }
                visible: !selection.pressed
                spacing: 10

                Pill {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 4
                    Repeater {
                        model: root.modes
                        Chip {
                            captureStyle: true
                            required property string modelData
                            required property int index
                            text: modelData
                            on: index === root.mode
                            onClicked: root.mode = index
                        }
                    }
                    Item {
                        width: 12; height: 38
                        Rectangle { anchors.centerIn: parent; width: 4; height: 4; radius: 2; color: Theme.mute }
                    }
                    Chip {
                        captureStyle: true
                        text: root.delay ? `Timer ${root.delays[root.delay]}s` : "Timer off"
                        on: root.delay > 0
                        onClicked: root.delay = (root.delay + 1) % root.delays.length
                    }
                }

                Pill {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 46
                    spacing: 6
                    pad: 8
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        leftPadding: 12
                        rightPadding: 8
                        text: ["Drag and release to capture", "Click a window to capture", "Entire screen selected",
                               root.drag.width > 2 ? "Area selected" : "Drag an area or record this screen"][root.mode]
                        font { family: Theme.ui; pixelSize: 17 }
                        color: Theme.fg
                    }
                    Chip {
                        captureStyle: true
                        visible: root.mode === 0 || root.mode === 3
                        text: "Zoom"
                        on: root.zoom
                        onClicked: root.zoom = !root.zoom
                    }
                    Chip {
                        captureStyle: true
                        visible: root.mode === 2 || root.mode === 3
                        text: root.mode === 3 ? "Start recording" : "Capture screen"
                        on: true
                        onClicked: root.fire()
                    }
                    Chip { captureStyle: true; text: "Cancel"; onClicked: root.close() }
                }
            }
        }
    }

    // ============ shot: the frame flashes, the snapshot slides in as a card in the bottom-right corner ============
    PanelWindow {
        id: fired
        screen: root.scr
        visible: false
        anchors { left: true; right: true; top: true; bottom: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region { item: root.shotRec ? null : card } // clicks pass through outside the card
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "glyph-shot"

        Stage {
            id: fstage

            // flash: the captured region glows white and fades. Recording -- a red frame outside, without fill or glow:
            // the recorder starts while it fades and must not end up in the frame. ponytail: for full-screen recording the frame is off-screen -- not visible
            Rectangle {
                id: flash
                readonly property real o: root.shotRec ? 4 : 0
                x: root.shotRect.x - o
                y: root.shotRect.y - o
                width: root.shotRect.width + o * 2
                height: root.shotRect.height + o * 2
                color: root.shotRec ? "transparent" : Theme.fade(Theme.fg, 0.12)
                border { width: 2; color: root.shotRec ? Theme.red : Theme.fg }
                layer.enabled: fired.visible && !root.shotRec
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Theme.glow
                    shadowBlur: 0.7
                    blurMax: 20
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 0
                }
            }

            // card: Surface, 40 rounding, snapshot with 24 rounding -- concentric
            GlassSurface {
                id: card
                property real t: 0
                visible: !root.shotRec
                x: fstage.width - 28 - width + 48 * (1 - t)
                y: fstage.height - 28 - height
                opacity: t
                width: 360
                height: col.height + 32
                radius: 40
                color: Theme.materialColor(this, "menuSurface")
                border { width: 1; color: Theme.s2 }

                Column {
                    id: col
                    x: 16
                    y: 16
                    width: parent.width - 32
                    spacing: 16
                    Item {
                        width: parent.width
                        height: 184
                        layer.enabled: true
                        layer.effect: MultiEffect { maskEnabled: true; maskSource: thumbMask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                        Rectangle { anchors.fill: parent; color: Theme.s2 }
                        Image {
                            anchors.fill: parent
                            source: root.shot ? "file://" + root.shot : ""
                            sourceSize: Qt.size(328, 184)
                            fillMode: Image.PreserveAspectCrop
                            cache: false // after editing the same path -- reload
                        }
                    }
                    Item {
                        width: parent.width
                        height: cdims.height
                        Num { id: cdims; x: 8; text: root.shotDims; font.pixelSize: 30 }
                        Lb { anchors { right: parent.right; rightMargin: 8; bottom: parent.bottom } text: root.shotWhat; px: 11 }
                    }
                    Text {
                        x: 8
                        text: root.copied ? "Saved & copied   ·   Click to edit" : "Saved to shots   ·   Click to edit"
                        color: Theme.fg
                        font { family: Theme.ui; pixelSize: 19; weight: Font.DemiBold }
                    }
                }
                Rectangle { id: thumbMask; width: 328; height: 184; radius: 24; visible: false; layer.enabled: true }

                TapHandler { onTapped: { fx.stop(); fired.visible = false; editor.open(root.shot, root.scr); } }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }

        // the flash fades over 0.9 s, the card slides in from the right, hangs for a couple of seconds and leaves the same way
        SequentialAnimation {
            id: fx
            PropertyAction { target: fired; property: "visible"; value: true }
            ParallelAnimation {
                NumberAnimation { target: flash; property: "opacity"; from: 1; to: 0; duration: 900; easing.type: Easing.OutQuad }
                NumberAnimation { target: card; property: "t"; from: 0; to: 1; duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide }
            }
            PauseAnimation { duration: 4500 }
            NumberAnimation { target: card; property: "t"; to: 0; duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide }
            PropertyAction { target: fired; property: "visible"; value: false }
        }
    }

    // dotted line: a row or column of dots with step 8 -- a line of thickness 8 gives exactly one row
    component Dots: Image {
        fillMode: Image.Tile
        horizontalAlignment: Image.AlignLeft
        verticalAlignment: Image.AlignTop
        source: "data:image/svg+xml," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" width="8" height="8"><circle cx="4" cy="4" r="1.2" fill="#${Theme.hex(Theme.fg)}"/></svg>`)
    }
}
