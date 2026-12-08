import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

import "../theme"

Scope {
    id: root

    property var anchorWindow: null
    property real originWidth: 180
    property real originHeight: 38
    property bool animating: false
    property real progress: 0

    function setOrigin(window, width, height) {
        if (window)
            anchorWindow = window

        originWidth = Math.max(width, 1)
        originHeight = Math.max(height, 1)
    }

    function open() {
        if (animating || rofiProcess.running)
            return

        animating = true
        expansion.start()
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
            rofiReadyDelay.stop()

            if (exitCode > 1)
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
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        visible: root.animating
        color: "transparent"

        Item {
            id: overlay
            anchors.fill: parent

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
            rofiReadyDelay.start()
        }
    }

    Timer {
        id: rofiReadyDelay
        interval: 1200
        onTriggered: root.animating = false
    }

    NumberAnimation {
        id: collapse
        target: root
        property: "progress"
        from: 1
        to: 0
        duration: 260
        easing.type: Easing.InOutCubic

        onFinished: root.animating = false
    }
}
