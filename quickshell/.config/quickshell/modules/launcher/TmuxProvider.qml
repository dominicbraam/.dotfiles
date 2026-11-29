import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var directories: []
    property var newSessionDirectories: []
    property var sessions: []
    property var filteredResults: []

    property string operation: ""
    property string query: ""
    property string searchRoot: Quickshell.env("HOME")

    function search(operationName, searchQuery, rootPath) {
        operation = operationName
        query = searchQuery

        if (operationName === "cd") {
            directoryProcess.command = [
                "fd",
                "--type", "directory",
                "--exclude", ".git",
                "--exclude", "node_modules",
                "--exclude", ".cache",
                ".",
                Quickshell.env("HOME")
            ]

            directoryProcess.running = true

        } else if (
            operationName === "tn" ||
            operationName === "tnNested"
        ) {
            const requestedRoot = rootPath && rootPath.trim().length > 0
                ? rootPath.trim()
                : Quickshell.env("HOME")

            const depth = operationName === "tnNested" ? 2 : 1

            searchRoot = requestedRoot.replace(/\/+$/, "")

            newDirectoryProcess.command = [
                "fd",
                "--hidden",
                `--min-depth=${depth}`,
                `--max-depth=${depth}`,
                "--type", "directory",
                "--exclude", ".git",
                "--exclude", "node_modules",
                "--exclude", ".cache",
                "",
                requestedRoot
            ]

            newDirectoryProcess.running = true

        } else if (operationName === "ta") {
            sessionProcess.running = true
        }
    }

    function relativePath(path) {
        const normalizedRoot = searchRoot.replace(/\/+$/, "")
        const normalizedPath = path.replace(/\/+$/, "")

        if (normalizedPath.startsWith(normalizedRoot + "/"))
            return normalizedPath.substring(normalizedRoot.length + 1)

        return normalizedPath.replace(/^\.\/+/, "")
    }

    function sessionNameForDirectory(path, operationName) {
        const relative = relativePath(path)

        if (operationName === "tnNested")
            return relative.replace(/[\/.]/g, "_")

        const basename = relative.split("/").pop()

        return basename.replace(/\./g, "_")
    }

    function filterDirectories() {
        const q = query.trim().toLowerCase()

        filteredResults = directories
            .filter(path => path.toLowerCase().includes(q))
            .map(path => ({
                name: path,
                path: path,
                operation: "cd"
            }))
    }

    function filterNewDirectories() {
        const q = query.trim().toLowerCase()
        const nested = operation === "tnNested"

        filteredResults = newSessionDirectories
            .filter(path => {
                const relative = relativePath(path)
                const parts = relative.split("/").filter(part => part.length > 0)
                const name = parts[parts.length - 1]
                const tag = nested && parts.length > 1
                    ? parts[parts.length - 2]
                    : ""

                const sessionName = sessionNameForDirectory(
                    path,
                    operation
                )

                return relative.toLowerCase().includes(q) ||
                       name.toLowerCase().includes(q) ||
                       tag.toLowerCase().includes(q) ||
                       sessionName.toLowerCase().includes(q)
            })
            .map(path => {
                const relative = relativePath(path)
                const parts = relative.split("/").filter(part => part.length > 0)

                const name = parts[parts.length - 1]
                const tag = nested && parts.length > 1
                    ? parts[parts.length - 2]
                    : ""

                const sessionName = sessionNameForDirectory(
                    path,
                    operation
                )

                return {
                    name: name,
                    tag: tag,
                    path: path,
                    sessionName: sessionName,
                    operation: operation
                }
            })
    }

    function filterSessions() {
        const q = query.trim().toLowerCase()

        filteredResults = sessions
            .filter(session => session.toLowerCase().includes(q))
            .map(session => ({
                name: session,
                session: session,
                operation: "ta"
            }))
    }

    function execute(item) {
        if (!item)
            return

        if (item.operation === "cd") {
            Quickshell.execDetached([
                "kitty",
                "--working-directory",
                item.path
            ])

        } else if (
            item.operation === "tn" ||
            item.operation === "tnNested"
        ) {
            createOrAttachSession(item.path, item.sessionName)

        } else if (item.operation === "ta") {
            attachSession(item.session)
        }
    }

    function createOrAttachSession(path, sessionName) {
        Quickshell.execDetached([
            "kitty",
            "--working-directory",
            path,
            "tmux",
            "new-session",
            "-A",
            "-s",
            sessionName,
            "-c",
            path
        ])
    }

    function attachSession(session) {
        Quickshell.execDetached([
            "kitty",
            "tmux",
            "attach-session",
            "-t",
            session
        ])
    }

    Process {
        id: directoryProcess

        command: []

        stdout: StdioCollector {
            onStreamFinished: {
                root.directories = this.text
                    .split("\n")
                    .map(path => path.trim())
                    .filter(path => path.length > 0)

                root.filterDirectories()
            }
        }
    }

    Process {
        id: newDirectoryProcess

        command: []

        stdout: StdioCollector {
            onStreamFinished: {
                root.newSessionDirectories = this.text
                    .split("\n")
                    .map(path => path.trim())
                    .filter(path => path.length > 0)

                root.filterNewDirectories()
            }
        }
    }

    Process {
        id: sessionProcess

        command: [
            "sh",
            "-c",
            "tmux list-sessions -F '#{session_name}' 2>/dev/null || true"
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                root.sessions = this.text
                    .split("\n")
                    .map(session => session.trim())
                    .filter(session => session.length > 0)

                root.filterSessions()
            }
        }
    }
}
