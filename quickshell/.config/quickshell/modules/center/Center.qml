import QtQuick
import Quickshell
import Quickshell.Services.UPower
import "../../theme" as Theme

Item {
    id: root

    implicitWidth: content.implicitWidth + Theme.Theme.componentPadding * 2
	implicitHeight: 28

    Rectangle {
		anchors.fill: parent
		radius: Theme.Theme.capsuleRadius
		color: Theme.Theme.surface

        Row {
            id: content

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
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property var battery: UPower.displayDevice
}
