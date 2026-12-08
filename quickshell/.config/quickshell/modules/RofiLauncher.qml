import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

import "../theme"

Scope {
    id: root

    property var anchorWindow: null
    property var dashboardController: null
    property real originWidth: 180
    property real originHeight: 38
    property bool animating: false
    property real progress: 0
    property bool pendingDashboardOpen: false

    function setOrigin(window, width, height) {
        if (window)
            anchorWindow = window

        originWidth = Math.max(width, 1)
        originHeight = Math.max(height, 1)
    }

    function open() {
        if (animating || rofiProcess.running)
            return

        if (dashboardController && dashboardController.opened) {
            dashboardController.opened = false
        }

        animating = true
        expansion.start()
    }

    function closeForDashboard() {
        if (!rofiProcess.running && !animating) {
            dashboardController.opened = true
            return
        }

        pendingDashboardOpen = true

        if (rofiProcess.running) {
            rofiProcess.running = false
            return
        }

        expansion.stop()
        if (!collapse.running)
            collapse.start()
    }

    IpcHandler {
        target: "rofiLauncher"

        function open() {
            root.open()
        }
    }

    Process {
        id: rofiProcess

        command: ["rofi", "-show", "combi"]

        onExited: (exitCode, exitStatus) => {
            if (exitCode > 1 && !root.pendingDashboardOpen)
                console.error("Rofi exited with code:", exitCode)

            root.animating = true
            collapse.start()
        }
    }

    PanelWindow {
        id: transitionWindow

        screen: root.anchorWindow
            ? root.anchorWindow.screen : Quickshell.screens[0]
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        visible: root.animating
        color: "transparent"

        Item {
            id: overlay
            anchors.fill: parent

            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: 0.45 * root.progress
            }

            Rectangle {
                width: root.originWidth + (850 - root.originWidth) * root.progress
                height: root.originHeight + (520 - root.originHeight) * root.progress
                x: (parent.width - width) / 2
                y: ((30 - root.originHeight) / 2) * (1 - root.progress)
                clip: true
                color: Theme.background
                radius: Theme.radiusMedium
                    + (Theme.radiusLarge - Theme.radiusMedium) * root.progress
                topLeftRadius: Theme.radiusMedium * (1 - root.progress)
                topRightRadius: Theme.radiusMedium * (1 - root.progress)

                Rectangle {
                    width: parent.width
                    height: 30
                    color: Theme.backgroundSecondary

                    Row {
                        anchors {
                            left: parent.left
                            leftMargin: 16
                            verticalCenter: parent.verticalCenter
                        }
                        spacing: Theme.spacingMedium
                        opacity: Math.max(0, (root.progress - 0.75) / 0.25)

                        Rectangle {
                            width: 3
                            height: 12
                            radius: 2
                            color: Theme.textSecondary
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: "ROFI"
                            color: Theme.textPrimary
                            font.pixelSize: Theme.fontSmall
                            font.weight: Font.DemiBold
                            font.family: Theme.fontFamily
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: "QUICK LAUNCH"
                            color: Theme.textSecondary
                            font.pixelSize: Theme.fontSmall
                            font.family: Theme.fontFamily
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    Text {
                        anchors {
                            right: parent.right
                            rightMargin: 16
                            verticalCenter: parent.verticalCenter
                        }
                        text: "ESC  CLOSE"
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fontSmall
                        font.family: Theme.fontFamily
                        opacity: Math.max(0, (root.progress - 0.75) / 0.25)
                    }

                    Rectangle {
                        anchors {
                            left: parent.left
                            right: parent.right
                            bottom: parent.bottom
                        }
                        height: 1
                        color: Theme.background
                    }
                }
            }
        }
    }

    NumberAnimation {
        id: expansion
        target: root
        property: "progress"
        from: 0
        to: 1
        duration: 260
        easing.type: Easing.InOutCubic

        onFinished: {
            rofiProcess.running = true
        }
    }

    NumberAnimation {
        id: collapse
        target: root
        property: "progress"
        to: 0
        duration: 260
        easing.type: Easing.InOutCubic

        onFinished: {
            root.animating = false
            if (root.pendingDashboardOpen) {
                root.pendingDashboardOpen = false
                root.dashboardController.opened = true
            }
        }
    }
}
