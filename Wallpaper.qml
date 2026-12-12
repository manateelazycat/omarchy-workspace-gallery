pragma Singleton
import "."
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string currentBackgroundLink:
        `${Quickshell.env("HOME") || ""}/.local/state/omarchy/current/background`
    property url requestedUrl: ""
    property url readyUrl: ""

    function setBackground(path) {
        const resolved = String(path || "").trim();
        if (!resolved) {
            root.requestedUrl = "";
            root.readyUrl = "";
            return;
        }

        const url = resolved.startsWith("file://") ? resolved : `file://${resolved}`;
        root.requestedUrl = url;
        root.readyUrl = url;
    }

    function refresh() {
        if (!readBackground.running)
            readBackground.running = true;
    }

    Process {
        id: readBackground
        command: [
            "sh",
            "-c",
            [
                'link="$1"',
                'bg=$(readlink -f "$link" 2>/dev/null || true)',
                'if [ -f "$bg" ]; then printf "%s\\n" "$bg"; exit 0; fi',
                'bg=$(omarchy-shell shell selectedBackground 2>/dev/null || true)',
                'if [ -f "$bg" ]; then printf "%s\\n" "$bg"; exit 0; fi',
                'bg=$(find -L "${HOME}/.local/state/omarchy/current/theme/backgrounds" -maxdepth 1 -type f \\( -iname "*.webp" -o -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" \\) ! -name "omarchy.*" 2>/dev/null | LC_ALL=C sort | head -n 1)',
                'if [ -f "$bg" ]; then printf "%s\\n" "$bg"; fi'
            ].join("; "),
            "sh",
            root.currentBackgroundLink
        ]
        stdout: StdioCollector {
            onStreamFinished: root.setBackground(text)
        }
    }

    Component.onCompleted: root.refresh()

    // The symlink only matters while the overview can display it; chase it
    // then instead of spawning readlink every 5 s for a hidden panel.
    Timer {
        interval: 5000
        repeat: true
        running: GlobalStates.overviewOpen === true
        onTriggered: root.refresh()
    }

    Connections {
        target: GlobalStates
        function onOverviewOpenChanged() {
            if (GlobalStates.overviewOpen)
                root.refresh();
        }
    }
}
