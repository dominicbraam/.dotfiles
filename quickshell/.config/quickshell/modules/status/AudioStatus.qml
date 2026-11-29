import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme" as Theme

Item {
    id: root

    signal interaction()

    implicitWidth: statusRow.implicitWidth + 20
    implicitHeight: 28

    property bool volumeMuted: false
    property bool micMuted: false

    property real volumeLevel: 0
    property bool volumeDisplayActive: false

    function refresh() {
        volumeProcess.command = ["amixer", "sget", "Master"]
        volumeProcess.running = true

        micProcess.command = ["amixer", "sget", "Capture"]
        micProcess.running = true
    }

    function showVolume() {
        volumeDisplayProcess.command = ["amixer", "sget", "Master"]
        volumeDisplayProcess.running = true
    }

    function displayVolume(level, isMuted) {
        volumeLevel = level
        volumeMuted = isMuted
        volumeDisplayActive = true
        collapseTimer.restart()
    }

    function hideVolume() {
        volumeDisplayActive = false
    }

    Process {
        id: volumeProcess

        stdout: StdioCollector {
            onStreamFinished: {
                const match = this.text.match(/Front Left:.*\[(on|off)\]/)

                if (match)
                    root.volumeMuted = match[1] === "off"
            }
        }
    }

    Process {
        id: volumeDisplayProcess

        stdout: StdioCollector {
            onStreamFinished: {
                const volumeMatch = this.text.match(/Front Left:.*\[(\d+)%\]/)
                const muteMatch = this.text.match(/Front Left:.*\[(on|off)\]/)

                if (volumeMatch && muteMatch) {
                    root.displayVolume(
                        parseInt(volumeMatch[1]) / 100,
                        muteMatch[1] === "off"
                    )
                }
            }
        }
    }

    Process {
        id: micProcess

        stdout: StdioCollector {
            onStreamFinished: {
                const match = this.text.match(/\[(on|off)\]/)

                if (match)
                    root.micMuted = match[1] === "off"
            }
        }
    }

    IpcHandler {
        target: "audioStatus"

        function refresh(): void {
            root.interaction()
            root.refresh()
        }

        function showVolume(): void {
            root.interaction()
            root.showVolume()
        }
    }

    Timer {
        id: collapseTimer

        interval: 1600
        onTriggered: root.hideVolume()
    }

    Component.onCompleted: refresh()

    Rectangle {
        anchors.fill: parent
        radius: Theme.Theme.capsuleRadius
        color: Theme.Theme.surface
        border.width: 1
        border.color: Theme.Theme.border
        clip: true

        Row {
            id: statusRow

            anchors {
                left: parent.left
                leftMargin: 10
                verticalCenter: parent.verticalCenter
            }

            spacing: 8

            Text {
                text: root.micMuted ? "󰍭" : "󰍬"

                color: root.micMuted
                    ? Theme.Theme.error
                    : Theme.Theme.success

                font.family: "Symbols Nerd Font Mono"
                font.pixelSize: 16

                Behavior on color {
                    ColorAnimation {
                        duration: 60
                    }
                }
            }

            Text {
                text: root.volumeMuted ? "󰖁" : "󰕾"

                color: root.volumeMuted
                    ? Theme.Theme.error
                    : Theme.Theme.textPrimary

                font.family: "Symbols Nerd Font Mono"
                font.pixelSize: 16

                Behavior on color {
                    ColorAnimation {
                        duration: 60
                    }
                }
            }

            Item {
                id: volumeDisplay

                width: root.volumeDisplayActive ? 140 : 0
                height: 22
                clip: true

                Behavior on width {
                    NumberAnimation {
                        duration: 15
                        easing.type: Easing.Linear
                    }
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 6

                    Rectangle {
                        width: 100
                        height: 8
                        radius: Theme.Theme.capsuleRadius
                        color: Theme.Theme.surfaceAlt

                        anchors.verticalCenter: parent.verticalCenter

                        Rectangle {
                            width: parent.width * (
                                root.volumeMuted ? 0 : root.volumeLevel
                            )

                            height: parent.height
                            radius: parent.radius
                            color: Theme.Theme.accent
                        }
                    }

                    Text {
                        text: root.volumeMuted
                            ? "0%"
                            : `${Math.round(root.volumeLevel * 100)}%`

                        color: root.volumeMuted
                            ? Theme.Theme.error
                            : Theme.Theme.textPrimary

                        font.family: Theme.Theme.fontFamily
                        font.pixelSize: Theme.Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }
}
