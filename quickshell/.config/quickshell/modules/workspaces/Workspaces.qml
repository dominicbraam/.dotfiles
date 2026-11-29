import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../theme" as Theme

Item {
    id: root

    required property var screen

    readonly property var monitor: Hyprland.monitorFor(screen)

    implicitWidth: workspaceRow.implicitWidth
    implicitHeight: workspaceRow.implicitHeight

    Row {
        id: workspaceRow

        spacing: Theme.Theme.componentSpacing

        Repeater {
            model: ScriptModel {
                values: (Hyprland.workspaces?.values ?? [])
                    .filter(w =>
                        w.id > 0 &&
                        w.monitor?.id === root.monitor?.id &&
                        (w.active || w.toplevels.values.length > 0)
                    )
                    .sort((a, b) => a.id - b.id)
            }

            delegate: Rectangle {
				required property var modelData

				width: modelData.active ? 36 : 28
				height: 27
				radius: Theme.Theme.componentRadius

				color: modelData.active
					? Theme.Theme.accent
					: Theme.Theme.surface

				Behavior on width {
					NumberAnimation {
						duration: Theme.Theme.animationDuration
						easing.type: Easing.OutCubic
					}
				}

				Behavior on color {
					ColorAnimation {
						duration: Theme.Theme.animationDuration
						easing.type: Easing.OutCubic
					}
				}

				Text {
					anchors.centerIn: parent

					text: modelData.id

					color: modelData.active
						? Theme.Theme.background
						: Theme.Theme.textSecondary

					font.family: Theme.Theme.fontFamily
					font.pixelSize: Theme.Theme.fontSizeSmall
					font.weight: modelData.active
						? Font.DemiBold
						: Font.Normal

					Behavior on color {
						ColorAnimation {
							duration: Theme.Theme.animationDuration
						}
					}
				}
            }
        }
    }
}
