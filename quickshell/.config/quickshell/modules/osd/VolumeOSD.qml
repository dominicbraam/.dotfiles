import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme" as Theme

Item {
    id: root

    implicitWidth: 220
    implicitHeight: 52

    property bool active: false
    property real volumeLevel: 0
    property bool muted: false

    property var pendingCommands: []
    property string operation: ""

    readonly property real fillLevel: Math.max(
        0,
        Math.min(volumeLevel, 1)
    )

    function show(level, isMuted) {
        console.log("OSD SHOW: level =", level, "muted =", isMuted)

        volumeLevel = level
        muted = isMuted
        active = true
        hideTimer.restart()
    }

    function runCommands(commands) {
        pendingCommands = commands
        runNextCommand()
    }

    function runNextCommand() {
        if (pendingCommands.length === 0) {
            queryProcess.command = ["amixer", "sget", "Master"]
            queryProcess.running = true
            return
        }

        const nextCommand = pendingCommands[0]
        pendingCommands = pendingCommands.slice(1)

        commandProcess.command = nextCommand
        commandProcess.running = true
    }

	function handleVolumeOutput(output) {
		const volumeMatch = output.match(/\[(\d+)%\]/)
		const muteMatch = output.match(/\[(on|off)\]/)

		if (volumeMatch && muteMatch) {
			statusRefreshProcess.command = [
				"qs", "ipc", "call", "audioStatus", "showVolume"
			]
			statusRefreshProcess.running = true
		}
	}

    function handleDown() {
        queryProcess.command = ["amixer", "sget", "Master"]
        operation = "down"
        queryProcess.running = true
    }

    function handleMute() {
        queryProcess.command = ["amixer", "sget", "Master"]
        operation = "mute"
        queryProcess.running = true
    }

    Process {
        id: commandProcess

        onExited: {
            root.runNextCommand()
        }
    }

    Process {
        id: micToggleProcess

        onExited: {
            console.log("MIC TOGGLE PROCESS EXITED:", exitCode)

            statusRefreshProcess.command = [
                "qs", "ipc", "call", "audioStatus", "refresh"
            ]
            statusRefreshProcess.running = true
        }
    }

    Process {
        id: statusRefreshProcess
    }

    Process {
        id: queryProcess

        stdout: StdioCollector {
            onStreamFinished: {
                const output = this.text

                if (root.operation === "down") {
                    root.operation = ""

                    const volumeMatch = output.match(/\[(\d+)%\]/)
                    const muteMatch = output.match(/\[(on|off)\]/)

                    if (!volumeMatch || !muteMatch)
                        return

                    const volume = parseInt(volumeMatch[1])
                    const isMuted = muteMatch[1] === "off"

                    if (volume <= 5) {
                        if (volume !== 0) {
                            root.runCommands([
                                ["amixer", "set", "Master", "5%-"],
                                ["amixer", "set", "Master", isMuted ? "unmute" : "mute"]
                            ])
                        }
                    } else {
                        root.runCommands([
                            ["amixer", "set", "Master", "unmute"],
                            ["amixer", "set", "Master", "5%-"]
                        ])
                    }

                    return
                }

                if (root.operation === "mute") {
                    root.operation = ""

                    const volumeMatch = output.match(/\[(\d+)%\]/)
                    const muteMatch = output.match(/\[(on|off)\]/)

                    if (!volumeMatch || !muteMatch)
                        return

                    const volume = parseInt(volumeMatch[1])
                    const isMuted = muteMatch[1] === "off"

                    if (volume === 0) {
                        root.runCommands([
                            ["amixer", "set", "Master", "unmute"],
                            ["amixer", "set", "Master", "5%+"]
                        ])
                    } else {
                        root.runCommands([
                            ["amixer", "set", "Master", isMuted ? "unmute" : "mute"]
                        ])
                    }

                    return
                }

                root.handleVolumeOutput(output)
            }
        }
    }

    IpcHandler {
        target: "volume"

        function up(): void {
            root.runCommands([
                ["amixer", "set", "Master", "unmute"],
                ["amixer", "set", "Master", "5%+"]
            ])
        }

        function down(): void {
            root.handleDown()
        }

        function mute(): void {
            root.handleMute()
        }

        function micMute(): void {
            console.log("MIC MUTE HANDLER FIRED")

            micToggleProcess.command = [
                "amixer", "set", "Capture", "toggle"
            ]
            micToggleProcess.running = true
        }
    }

    Timer {
        id: hideTimer
        interval: 1600
        onTriggered: root.active = false
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.Theme.componentRadius
        color: Theme.Theme.surface
        border.width: 1
        border.color: Theme.Theme.border

        Text {
            anchors {
                left: parent.left
                top: parent.top
                leftMargin: 14
                topMargin: 9
            }

            text: "VOLUME"
            color: Theme.Theme.textSecondary
            font.family: Theme.Theme.fontFamily
            font.pixelSize: Theme.Theme.fontSizeSmall
            font.weight: Font.Medium
        }

        Text {
            anchors {
                right: parent.right
                top: parent.top
                rightMargin: 14
                topMargin: 9
            }

            text: root.muted
                ? "MUTED"
                : `${Math.round(root.volumeLevel * 100)}%`

            color: root.muted
                ? Theme.Theme.error
                : Theme.Theme.textPrimary

            font.family: Theme.Theme.fontFamily
            font.pixelSize: Theme.Theme.fontSizeSmall
            font.weight: Font.DemiBold
        }

        Rectangle {
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
                leftMargin: 14
                rightMargin: 14
                bottomMargin: 11
            }

            height: 5
            radius: Theme.Theme.capsuleRadius
            color: Theme.Theme.surfaceAlt

            Rectangle {
                width: parent.width * (root.muted ? 0 : root.fillLevel)
                height: parent.height
                radius: parent.radius
                color: Theme.Theme.accent

                Behavior on width {
                    NumberAnimation {
                        duration: Theme.Theme.animationDuration
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }

    opacity: active ? 1 : 0
    visible: active || opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.Theme.animationDuration
            easing.type: Easing.OutCubic
        }
    }
}
