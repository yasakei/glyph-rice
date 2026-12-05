import QtQuick
import Quickshell
import Quickshell.Io
import qs

Scope {
    id: root
    property bool light: Theme.light
    property real strength: 0.50
    property var activeJob: null
    signal ready()
    function cancel() {
        deadline.stop();
        const old = activeJob;
        activeJob = null;
        if (old) { old.running = false; old.destroy(); }
    }
    function sample(x, y, w, h) {
        cancel();
        light = Theme.light;
        strength = 0.50;
        if (!Theme.glass) { ready(); return; }
        const job = worker.createObject(root, { command: ["python3", Quickshell.shellPath("settings/menu-backdrop.py"), String(Math.round(x)), String(Math.round(y)), String(Math.round(w)), String(Math.round(h))] });
        activeJob = job;
        deadline.restart();
        job.running = true;
    }
    Timer {
        id: deadline
        interval: 1200
        onTriggered: { root.cancel(); root.ready(); }
    }
    Component {
        id: worker
        Process {
            id: job
            property string result: ""
            stdout: StdioCollector { onStreamFinished: job.result = text }
            onExited: {
                if (root.activeJob !== job) return;
                root.activeJob = null;
                deadline.stop();
                try {
                    const value = JSON.parse(job.result);
                    if (!value.fallback) { root.light = value.light; root.strength = value.opacity; }
                } catch (e) {}
                root.ready();
                job.destroy();
            }
        }
    }
}
