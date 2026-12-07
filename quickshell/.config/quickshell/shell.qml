import "./modules/center"
import "./modules/osd"
import "./modules/status"
import "./modules/workspaces"
import "./theme" as Theme
import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    // Reservation
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            implicitHeight: 40
            color: "transparent"
            exclusiveZone: implicitHeight
            exclusionMode: ExclusionMode.Normal
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            anchors {
                top: true
                left: true
                right: true
            }

        }

    }

    // Background dimmer
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            color: "transparent"
            surfaceFormat.opaque: false
            visible: Theme.LauncherState.overlayActive
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.45)
            }

        }

    }

    // Workspaces
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            implicitWidth: workspaces.implicitWidth
            implicitHeight: workspaces.implicitHeight
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            anchors {
                top: true
                left: true
            }

            margins {
                top: 12
                left: 12
            }

            Workspaces {
                id: workspaces

                screen: modelData
            }

        }

    }

    // Center Capsule / Launcher
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            implicitWidth: center.implicitWidth
            implicitHeight: center.implicitHeight
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: center.launcherOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.layer: WlrLayer.Overlay

            anchors {
                top: true
            }

            margins {
                top: 12
            }

            Center {
                id: center
            }

        }

    }

    // Volume OSD
    Variants {
        model: Quickshell.screens

        PanelWindow {
            visible: true
            implicitWidth: 1
            implicitHeight: 1
            exclusionMode: ExclusionMode.Ignore

            anchors {
                top: true
                left: true
            }

            VolumeOSD {
                anchors.fill: parent
            }

        }

    }

    // Persistent Audio Status
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            property bool audioElevated: false

            screen: modelData
            implicitWidth: audioStatus.implicitWidth
            implicitHeight: audioStatus.implicitHeight
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.layer: audioElevated ? WlrLayer.Overlay : WlrLayer.Bottom

            anchors {
                top: true
                left: true
            }

            margins {
                top: 12
                left: (modelData.width / 2) + 100
            }

            AudioStatus {
                id: audioStatus
            }

            Connections {
                function onInteraction() {
                    audioElevated = true;
                    elevationTimer.restart();
                }

                target: audioStatus
            }

            Timer {
                id: elevationTimer

                interval: 1500
                onTriggered: audioElevated = false
            }

        }

    }

}
