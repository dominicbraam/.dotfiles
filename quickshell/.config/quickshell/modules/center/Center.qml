import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.UPower
import "../../theme" as Theme
import "../launcher"

Item {
    id: root

    property bool launcherOpen: false
    property string searchText: ""
    property string launcherEmoji: "🚀"
	property bool showResultIcons: true

    // Which provider the shared launcher currently uses.
    property string launcherMode: "apps"

    // Unified results used by the same ListView.
    property var displayedResults: []

    implicitWidth: launcherOpen ? 520 : content.implicitWidth + Theme.Theme.componentPadding * 2
    implicitHeight: launcherOpen ? launcherColumn.implicitHeight + 28 : 28

    function updateResults() {
        if (launcherMode === "ssh") {
            sshProvider.filter(searchText)

            displayedResults = sshProvider.filteredHosts.map(host => ({
                name: host,
                icon: "network-server",
                host: host,
                mode: "ssh"
            }))
        } else {
            appProvider.filter(searchText)

            displayedResults = appProvider.filteredApps.map(app => ({
                name: app.name,
                icon: app.icon,
                entry: app,
                mode: "apps"
            }))
        }

        appList.currentIndex = displayedResults.length > 0 ? 0 : -1
    }

    function openLauncher(mode) {
        launcherMode = mode
		showResultIcons = mode === "apps"
        launcherOpen = true
        Theme.LauncherState.overlayActive = true
        searchText = ""

        updateResults()

        Qt.callLater(() => searchInput.forceActiveFocus())
    }

    function closeLauncher() {
        launcherOpen = false
        Theme.LauncherState.overlayActive = false
        searchText = ""
        displayedResults = []
    }

    function toggleApps() {
        if (launcherOpen && launcherMode === "apps")
            closeLauncher()
        else
            openLauncher("apps")
    }

    function toggleSSH() {
        if (launcherOpen && launcherMode === "ssh")
            closeLauncher()
        else
            openLauncher("ssh")
    }

    function launchSelected() {
        if (appList.currentIndex < 0 ||
            appList.currentIndex >= displayedResults.length)
            return

        const selected = displayedResults[appList.currentIndex]

        closeLauncher()

        if (selected.mode === "ssh")
            sshProvider.connectToHost(selected.host)
        else
            appProvider.launch(selected.entry)
    }

    AppProvider {
        id: appProvider
    }

    SSHProvider {
        id: sshProvider
    }

    IpcHandler {
        target: "center"

        function toggleApps(): void {
            root.toggleApps()
        }

        function toggleSSH(): void {
            root.toggleSSH()
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: launcherOpen ? Theme.Theme.componentRadius : Theme.Theme.capsuleRadius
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

        // Shared launcher UI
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
                    text: root.launcherMode === "ssh" ? "󰣀" : root.launcherEmoji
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
                                appList.positionViewAtIndex(appList.currentIndex, ListView.Contain)
                            }
                            event.accepted = true
                        } else if (event.key === Qt.Key_Up) {
                            if (appList.currentIndex > 0) {
                                appList.currentIndex--
                                appList.positionViewAtIndex(appList.currentIndex, ListView.Contain)
                            }
                            event.accepted = true
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.launchSelected()
                            event.accepted = true
                        }
                    }

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter

                        text: root.launcherMode === "ssh"
                            ? "Search SSH hosts..."
                            : "Search applications..."

                        color: Theme.Theme.textSubtle
                        font: searchInput.font
                        visible: searchInput.text.length === 0
                    }
                }
            }

            // Separator only when results exist
            Rectangle {
                width: parent.width
                height: 1
                color: Theme.Theme.border
                visible: root.displayedResults.length > 0
            }

            // Results list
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
                    required property var modelData
                    required property int index

                    width: appList.width
                    height: 44

                    radius: Theme.Theme.componentRadius

                    color: appList.currentIndex === index
                        ? Theme.Theme.accent
                        : "transparent"

                    Row {
                        anchors {
                            fill: parent
                            leftMargin: 12
                            rightMargin: 12
                        }

                        spacing: 12

                        Image {
							visible: root.showResultIcons

                            source: Quickshell.iconPath(modelData.icon)
                            width: 24
                            height: 24

                            fillMode: Image.PreserveAspectFit

                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: modelData.name

                            color: appList.currentIndex === index
                                ? Theme.Theme.background
                                : Theme.Theme.textPrimary

                            font.family: Theme.Theme.fontFamily
                            font.pixelSize: 16
                            font.bold: true

                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        anchors.fill: parent

                        onClicked: {
                            appList.currentIndex = index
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
