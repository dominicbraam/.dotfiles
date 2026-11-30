import QtQuick
import Quickshell

Item {
    id: root

    property var apps: []
    property var filteredApps: []

    function rebuildApps() {
        let entries = [...DesktopEntries.applications.values]

        entries = entries.filter(entry =>
            entry && entry.name && !entry.noDisplay
        )

        entries.sort((a, b) => a.name.localeCompare(b.name))

        apps = entries
        filter("")
    }

    function filter(query) {
        const normalizedQuery = query.trim().toLowerCase()

        filteredApps = normalizedQuery === ""
            ? []
            : apps.filter(app =>
                app.name.toLowerCase().includes(normalizedQuery) ||
                (app.genericName && app.genericName.toLowerCase().includes(normalizedQuery)) ||
                (app.comment && app.comment.toLowerCase().includes(normalizedQuery))
            )
    }

	function launch(app) {
		if (!app)
			return

		if (app.runInTerminal) {
			Quickshell.execDetached({
				command: ["kitty", "--", ...app.command],
				workingDirectory: app.workingDirectory
			})
		} else {
			app.execute()
		}
	}

    Connections {
        target: DesktopEntries

        function onApplicationsChanged() {
            root.rebuildApps()
        }
    }

    Component.onCompleted: rebuildApps()
}
