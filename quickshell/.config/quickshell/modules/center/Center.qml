import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.UPower
import "../../theme" as Theme
import "../launcher"

Item {
    id: root

    visible: !(Hyprland.activeToplevel?.wayland?.fullscreen ?? false)

    property bool launcherOpen: false
    property string searchText: ""
    property string launcherEmoji: "🚀"

    property string launcherMode: "apps"
    property bool showResultIcons: true
    property string tmuxRootPath: Quickshell.env("HOME")

    property var displayedResults: {
        if (launcherMode === "ssh") {
            return sshProvider.filteredHosts.map(host => ({
                name: host,
                icon: "network-server",
                host: host,
                mode: "ssh"
            }))
        }

        if (["cd", "tn", "tnNested", "ta"].includes(launcherMode)) {
            return tmuxProvider.filteredResults.map(item => ({
                name: item.name,
                item: item,
                mode: launcherMode
            }))
        }

		if (launcherMode === "emoji") {
			return emojiProvider.filteredEmojis.map(item => ({
				name: item.emoji + "  " + item.name,
				emoji: item,
				mode: "emoji"
			}))
		}

        return appProvider.filteredApps.map(app => ({
            name: app.name,
            icon: app.icon,
            entry: app,
            mode: "apps"
        }))
    }

    implicitWidth: launcherOpen
        ? 520
        : content.implicitWidth + Theme.Theme.componentPadding * 2

    implicitHeight: launcherOpen
        ? launcherColumn.implicitHeight + 28
        : 28

    function updateResults() {
        if (launcherMode === "ssh") {
            sshProvider.filter(searchText)
        } else if (
            ["cd", "tn", "tnNested", "ta"].includes(launcherMode)
        ) {
            tmuxProvider.search(
                launcherMode,
                searchText,
                tmuxRootPath
            )
		} else if (launcherMode === "emoji") {
			emojiProvider.filter(searchText)
        } else {
            appProvider.filter(searchText)
        }

        Qt.callLater(() => {
            appList.currentIndex = displayedResults.length > 0 ? 0 : -1
        })
    }

    function openLauncher(mode, rootPath) {
        launcherMode = mode
        showResultIcons = mode === "apps"
        launcherOpen = true

        Theme.LauncherState.overlayActive = true

        searchText = ""

        if (
            (mode === "tn" || mode === "tnNested") &&
            rootPath &&
            rootPath.trim().length > 0
        ) {
            tmuxRootPath = rootPath.trim()
        } else if (mode === "tn" || mode === "tnNested") {
            tmuxRootPath = Quickshell.env("HOME")
        }

        updateResults()

        Qt.callLater(() => searchInput.forceActiveFocus())
    }

    function closeLauncher() {
        launcherOpen = false
        Theme.LauncherState.overlayActive = false
        searchText = ""
    }

    function toggleMode(mode, rootPath) {
        if (launcherOpen && launcherMode === mode)
            closeLauncher()
        else
            openLauncher(mode, rootPath)
    }

    function launchSelected() {
        if (appList.currentIndex < 0 ||
            appList.currentIndex >= displayedResults.length)
            return

        const selected = displayedResults[appList.currentIndex]

        closeLauncher()

        if (selected.mode === "ssh") {
            sshProvider.connectToHost(selected.host)
        } else if (selected.mode === "apps") {
            appProvider.launch(selected.entry)
		} else if (selected.mode === "emoji") {
			emojiProvider.selectEmoji(selected.emoji)
        } else {
            tmuxProvider.execute(selected.item)
        }
    }

    AppProvider {
        id: appProvider
    }

    SSHProvider {
        id: sshProvider
    }

    TmuxProvider {
        id: tmuxProvider
    }

	EmojiProvider {
		id: emojiProvider
	}

    IpcHandler {
        target: "center"

        function toggleApps(): void {
            root.toggleMode("apps")
        }

        function toggleSSH(): void {
            root.toggleMode("ssh")
        }

        function toggleCD(): void {
            root.toggleMode("cd")
        }

        // Default: one directory level, no tag.
        function toggleTmuxNew(rootPath: string): void {
            root.toggleMode("tn", rootPath)
        }

        // Special: exactly two directory levels, with parent tags.
        function toggleTmuxNewNested(rootPath: string): void {
            root.toggleMode("tnNested", rootPath)
        }

        function toggleTmuxAttach(): void {
            root.toggleMode("ta")
        }

		function toggleEmoji(): void {
			root.toggleMode("emoji")
		}
    }

    Rectangle {
        anchors.fill: parent

        radius: launcherOpen
            ? Theme.Theme.componentRadius
            : Theme.Theme.capsuleRadius

        color: Theme.Theme.surface
        border.width: 1
        border.color: Theme.Theme.border
        clip: true

        Behavior on width {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }

        Behavior on height {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }

        // Normal centre capsule
        Row {
            id: content

            visible: !root.launcherOpen
            anchors.centerIn: parent
            spacing: Theme.Theme.componentSpacing

            Text {
                text: Qt.formatDateTime(clock.date, "hh:mm")
                color: Theme.Theme.textPrimary
                font.family: Theme.Theme.fontFamily
                font.pixelSize: Theme.Theme.fontSizeNormal
                font.weight: Font.DemiBold
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: Qt.formatDateTime(clock.date, "ddd, d MMM")
                color: Theme.Theme.textSecondary
                font.family: Theme.Theme.fontFamily
                font.pixelSize: Theme.Theme.fontSizeSmall
                anchors.verticalCenter: parent.verticalCenter
            }

            Rectangle {
                width: 1
                height: 20
                color: Theme.Theme.border
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                visible: battery.percentage >= 0
                text: `${Math.round(battery.percentage * 100)}%`
                color: Theme.Theme.textPrimary
                font.family: Theme.Theme.fontFamily
                font.pixelSize: Theme.Theme.fontSizeNormal
                font.weight: Font.Medium
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // Shared launcher
        Column {
            id: launcherColumn

            visible: root.launcherOpen

            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 14
            }

            spacing: 12

            // Search row
            Row {
                width: parent.width
                height: 42
                spacing: 12

                Text {
                    text: {
                        if (root.launcherMode === "ssh")
                            return "󰣀"
                        if (root.launcherMode === "cd")
                            return "󰉋"
                        if (root.launcherMode === "tn" ||
                            root.launcherMode === "tnNested")
                            return "󰘳"
                        if (root.launcherMode === "ta")
                            return "󰘳"
						if (root.launcherMode === "emoji")
							return "󰞅"

                        return root.launcherEmoji
                    }

                    font.pixelSize: 24
                    anchors.verticalCenter: parent.verticalCenter
                }

                TextInput {
                    id: searchInput

                    width: parent.width - 44
                    height: parent.height

                    text: root.searchText

                    onTextChanged: {
                        root.searchText = text
                        root.updateResults()
                    }

                    color: Theme.Theme.textPrimary
                    selectionColor: Theme.Theme.accent
                    selectedTextColor: Theme.Theme.background

                    font.family: Theme.Theme.fontFamily
                    font.pixelSize: 20
                    font.bold: true

                    verticalAlignment: TextInput.AlignVCenter
                    focus: root.launcherOpen
                    clip: true

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            root.closeLauncher()
                            event.accepted = true
                        } else if (event.key === Qt.Key_Down) {
                            if (appList.currentIndex < root.displayedResults.length - 1) {
                                appList.currentIndex++
                                appList.positionViewAtIndex(
                                    appList.currentIndex,
                                    ListView.Contain
                                )
                            }
                            event.accepted = true
                        } else if (event.key === Qt.Key_Up) {
                            if (appList.currentIndex > 0) {
                                appList.currentIndex--
                                appList.positionViewAtIndex(
                                    appList.currentIndex,
                                    ListView.Contain
                                )
                            }
                            event.accepted = true
                        } else if (
                            event.key === Qt.Key_Return ||
                            event.key === Qt.Key_Enter
                        ) {
                            root.launchSelected()
                            event.accepted = true
                        }
                    }

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter

                        text: {
                            if (root.launcherMode === "ssh")
                                return "Search SSH hosts..."
                            if (root.launcherMode === "cd")
                                return "Search directories..."
                            if (root.launcherMode === "tn")
                                return "New tmux session..."
                            if (root.launcherMode === "tnNested")
                                return "New nested tmux session..."
                            if (root.launcherMode === "ta")
                                return "Attach tmux session..."
							if (root.launcherMode === "emoji")
								return "Search emojis..."

                            return "Search applications..."
                        }

                        color: Theme.Theme.textSubtle
                        font: searchInput.font
                        visible: searchInput.text.length === 0
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.Theme.border
                visible: root.displayedResults.length > 0
            }

            ListView {
                id: appList

                width: parent.width
                height: root.displayedResults.length > 0
                    ? Math.min(root.displayedResults.length * 44, 220)
                    : 0

                visible: root.displayedResults.length > 0
                clip: true
                model: root.displayedResults
                spacing: 4

                delegate: Rectangle {
                    id: resultRow

                    required property string name
                    required property int index

                    property string resultTag: {
                        if (root.launcherMode !== "tnNested")
                            return ""

                        const result = root.displayedResults[index]

                        if (!result || !result.item || !result.item.tag)
                            return ""

                        return String(result.item.tag)
                    }

                    width: appList.width
                    height: 44

                    radius: Theme.Theme.componentRadius

                    color: appList.currentIndex === index
                        ? Theme.Theme.accent
                        : "transparent"

                    Image {
                        id: resultIcon

                        visible: root.showResultIcons
                        width: visible ? 24 : 0
                        height: 24

                        x: 12
                        anchors.verticalCenter: parent.verticalCenter

                        source: visible
                            ? Quickshell.iconPath(root.displayedResults[resultRow.index].icon)
                            : ""

                        fillMode: Image.PreserveAspectFit
                        z: 2
                    }

                    Text {
                        id: resultLabel

                        x: root.showResultIcons ? 48 : 12
                        width: resultRow.width - x -
                            (resultTagBadge.visible
                                ? resultTagBadge.width + 20
                                : 12)
                        height: resultRow.height

                        text: resultRow.name

                        color: appList.currentIndex === resultRow.index
                            ? Theme.Theme.background
                            : Theme.Theme.textPrimary

                        font.family: Theme.Theme.fontFamily
                        font.pixelSize: 16
                        font.bold: true

                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignLeft

                        elide: Text.ElideRight
                        opacity: 1
                        visible: true
                        z: 2
                    }

                    // Parent directory tag, nested tmux mode only.
                    Rectangle {
                        id: resultTagBadge

                        visible: resultRow.resultTag.length > 0

                        width: visible ? tagLabel.implicitWidth + 14 : 0
                        height: 24

                        anchors {
                            right: parent.right
                            rightMargin: 12
                            verticalCenter: parent.verticalCenter
                        }

                        radius: Theme.Theme.capsuleRadius
                        color: Theme.Theme.surfaceAlt
                        z: 2

                        Text {
                            id: tagLabel

                            anchors.centerIn: parent

                            text: resultRow.resultTag

                            color: Theme.Theme.textSecondary
                            font.family: Theme.Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        z: 1

                        onClicked: {
                            appList.currentIndex = resultRow.index
                            root.launchSelected()
                        }
                    }
                }
            }
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property var battery: UPower.displayDevice
}
