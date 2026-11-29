import QtQuick
import Quickshell
import Quickshell.Wayland

import "./modules/workspaces"
import "./modules/center"
import "./modules/osd"
import "./modules/status"

ShellRoot {
    // Reservation
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }

            implicitHeight: 40

            color: "transparent"

            exclusiveZone: implicitHeight
            exclusionMode: ExclusionMode.Normal

            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        }
    }

    // Workspaces
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData

            anchors {
                top: true
                left: true
            }

            margins {
                top: 12
                left: 12
            }

            implicitWidth: workspaces.implicitWidth
            implicitHeight: workspaces.implicitHeight

            color: "transparent"

            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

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

			anchors {
				top: true
			}

			margins {
				top: 12
			}

			implicitWidth: center.implicitWidth
			implicitHeight: center.implicitHeight

			color: "transparent"

			exclusionMode: ExclusionMode.Ignore

			WlrLayershell.keyboardFocus: center.launcherOpen
				? WlrKeyboardFocus.Exclusive
				: WlrKeyboardFocus.None

			Center {
				id: center
			}

			WlrLayershell.layer: WlrLayer.Top
		}
	}

    // Volume OSD
    Variants {
        model: Quickshell.screens

		PanelWindow {
			visible: true

			anchors {
				top: true
				left: true
			}

			implicitWidth: 1
			implicitHeight: 1

			exclusionMode: ExclusionMode.Ignore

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

            screen: modelData

            anchors {
                top: true
                left: true
            }

            margins {
                top: 12
                left: (modelData.width / 2) + 100
            }

            implicitWidth: audioStatus.implicitWidth
            implicitHeight: audioStatus.implicitHeight

            color: "transparent"

            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            AudioStatus {
                id: audioStatus
            }

			WlrLayershell.layer: WlrLayer.Bottom
        }
    }
}
