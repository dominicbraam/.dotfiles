import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var hosts: []
    property var filteredHosts: []

    function refresh() {
        hostProcess.running = true
    }

    function filter(query) {
        const normalizedQuery = query.trim().toLowerCase()

        filteredHosts = normalizedQuery === ""
            ? hosts
            : hosts.filter(host =>
                host.toLowerCase().includes(normalizedQuery)
            )
    }

    function connectToHost(host) {
        Quickshell.execDetached(["kitty", "ssh", host])
    }

    Process {
        id: hostProcess

        command: [
            "sh",
            "-c",
            "awk '$1 == \"Host\" { for (i = 2; i <= NF; i++) if ($i !~ /[*?]/ && $i !~ /^!/ && $i != \"localhost\") print $i }' ~/.ssh/config"
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                root.hosts = this.text
                    .split("\n")
                    .map(host => host.trim())
                    .filter(host => host.length > 0)

                root.filter("")
            }
        }
    }

    Component.onCompleted: refresh()
}
