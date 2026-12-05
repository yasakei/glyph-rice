pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property string pending: ""
    property string lastApplied: ""
    function apply(palette) {
        const value = JSON.stringify(palette);
        if (value === lastApplied) return;
        pending = value;
        settle.restart();
    }
    Timer {
        id: settle
        interval: 120
        onTriggered: {
            worker.input = root.pending;
            worker.exec(["python3", Quickshell.shellPath("settings/app-theme.py"), worker.input]);
        }
    }
    Process {
        id: worker
        property string input
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("Application palette:", text.trim()) }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) root.lastApplied = input;
        }
    }
}
