pragma Singleton

import QtQuick

QtObject {
    // Tokyo Night palette
    readonly property color background: "#1A1B26"
    readonly property color surface: "#24283B"
    readonly property color surfaceAlt: "#292E42"

	readonly property color textPrimary: "#C0CAF5"
	readonly property color textSecondary: "#A9B1D6"
	readonly property color textSubtle: "#565F89"

    readonly property color accent: "#7AA2F7"
    readonly property color accentSecondary: "#BB9AF7"

    readonly property color success: "#9ECE6A"
    readonly property color warning: "#E0AF68"
    readonly property color error: "#F7768E"

    readonly property color border: "#414868"

    // Geometry
    readonly property int componentRadius: 12
    readonly property int capsuleRadius: 999
    readonly property int componentPadding: 12
    readonly property int componentSpacing: 8

    // Typography
    readonly property string fontFamily: "Sans"
    readonly property int fontSizeSmall: 12
    readonly property int fontSizeNormal: 14
    readonly property int fontSizeLarge: 18

    // Animation
    readonly property int animationDuration: 180
}
