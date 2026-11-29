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

        } else if (operationName === "tn") {
            const requestedRoot = rootPath && rootPath.trim().length > 0
                ? rootPath.trim()
                : Quickshell.env("HOME")

            searchRoot = requestedRoot

            newDirectoryProcess.command = [
                "fd",
				"--hidden",
                "--max-depth=1",
                "--type", "directory",
                "",
                requestedRoot
            ]

            newDirectoryProcess.running = true

        } else if (operationName === "ta") {
            sessionProcess.running = true
        }
    }

    function sessionNameForDirectory(path) {
        const normalizedPath = path.replace(/\/+$/, "")
        const basename = normalizedPath.split("/").pop()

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

        filteredResults = newSessionDirectories
            .filter(path => {
                const sessionName = sessionNameForDirectory(path)

                return path.toLowerCase().includes(q) ||
                       sessionName.toLowerCase().includes(q)
            })
            .map(path => {
                const sessionName = sessionNameForDirectory(path)

                return {
                    name: sessionName,
                    path: path,
                    sessionName: sessionName,
                    operation: "tn"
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

        } else if (item.operation === "tn") {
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
