pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property string pending: ""
    property string lastApplied: ""
    function apply(palette) {
        pending = JSON.stringify(palette);
        settle.restart();
    }
    Timer {
        id: settle
        interval: 120
        onTriggered: {
            if (worker.input || root.pending === root.lastApplied) return;
            worker.input = root.pending;
            worker.exec(["python3", Quickshell.shellPath("settings/app-theme.py"), worker.input]);
        }
    }
    Process {
        id: worker
        property string input
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("Application palette:", text.trim()) }
        onExited: (exitCode, exitStatus) => {
            const completed = input;
            root.lastApplied = exitCode === 0 ? completed : "";
            input = "";
            if (root.pending !== completed) settle.restart();
        }
    }
}
