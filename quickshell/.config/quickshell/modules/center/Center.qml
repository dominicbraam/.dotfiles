import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.UPower
import "../../theme" as Theme

Item {
    id: root

    property bool launcherOpen: false
    property string searchText: ""
    property string launcherEmoji: "🚀"
    property var apps: []
    property var filteredApps: []

    implicitWidth: launcherOpen ? 520 : content.implicitWidth + Theme.Theme.componentPadding * 2
    implicitHeight: launcherOpen ? launcherColumn.implicitHeight + 28 : 28

    function rebuildApps() {
        let entries = [...DesktopEntries.applications.values]

        entries = entries.filter(entry =>
            entry && entry.name && !entry.noDisplay
        )

        entries.sort((a, b) => a.name.localeCompare(b.name))

        apps = entries
        filterApps()
    }

    function filterApps() {
        const query = searchText.trim().toLowerCase()

        filteredApps = query === ""
            ? []
            : apps.filter(app =>
                app.name.toLowerCase().includes(query) ||
                (app.genericName && app.genericName.toLowerCase().includes(query)) ||
                (app.comment && app.comment.toLowerCase().includes(query))
            )

        appList.currentIndex = filteredApps.length > 0 ? 0 : -1
    }

    function openLauncher() {
        launcherOpen = true
		Theme.LauncherState.overlayActive = true
        searchText = ""
        filterApps()
        Qt.callLater(() => searchInput.forceActiveFocus())
    }

    function closeLauncher() {
        launcherOpen = false
		Theme.LauncherState.overlayActive = false
        searchText = ""
    }

    function toggleLauncher() {
        if (launcherOpen)
            closeLauncher()
        else
            openLauncher()
    }

    function launchSelected() {
        if (appList.currentIndex < 0 || appList.currentIndex >= filteredApps.length)
            return

        const app = filteredApps[appList.currentIndex]
        closeLauncher()
        app.execute()
    }

    IpcHandler {
        target: "center"

        function toggleLauncher(): void {
            root.toggleLauncher()
        }
    }

    Connections {
        target: DesktopEntries

        function onApplicationsChanged() {
            root.rebuildApps()
        }
    }

    Component.onCompleted: rebuildApps()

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

        // Launcher content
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
                    text: root.launcherEmoji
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
                        root.filterApps()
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
                            if (appList.currentIndex < root.filteredApps.length - 1) {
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
                        text: "Search applications..."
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
                visible: root.filteredApps.length > 0
            }

            // Results list
            ListView {
                id: appList

                width: parent.width
                height: root.filteredApps.length > 0
                    ? Math.min(root.filteredApps.length * 44, 220)
                    : 0

                visible: root.filteredApps.length > 0

                clip: true
                model: root.filteredApps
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
