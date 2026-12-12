import Quickshell
import QtQuick

import "../../services"
import "../../theme"

Item {
    id: root

    property var dashboardController
    property var rofiLauncher
    property var quickNoteController
    property var panelWindow

    readonly property bool musicPlaying: MprisService.isPlaying
    readonly property int contentWidth: musicPlaying ? musicDisplay.implicitWidth : idleDisplay.implicitWidth

    implicitWidth: contentWidth + Theme.paddingHorizontal * 2
    implicitHeight: 30 + Theme.paddingVertical * 2

    function updateOrigins() {
        if (root.rofiLauncher)
            root.rofiLauncher.setOrigin(
                root.panelWindow, root.implicitWidth, root.implicitHeight)
        if (root.quickNoteController)
            root.quickNoteController.setOrigin(
                root.panelWindow, root.implicitWidth, root.implicitHeight)
    }

    Component.onCompleted: updateOrigins()
    onImplicitWidthChanged: updateOrigins()
    onImplicitHeightChanged: updateOrigins()

    TapHandler {
        enabled: root.dashboardController && !root.dashboardController.opened
        onTapped: root.dashboardController.toggleFromWindow(
                      root.panelWindow, root.implicitWidth, root.implicitHeight)
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.background
        radius: Theme.radiusMedium
    }

    IdleDisplay {
        id: idleDisplay
        anchors.centerIn: parent
        time: ClockService.timeShort
        visible: !root.musicPlaying
    }

    MusicDisplay {
        id: musicDisplay
        anchors.centerIn: parent

        timeHours: ClockService.hour.toString().padStart(2, "0")
        timeMinutes: ClockService.minute.toString().padStart(2, "0")

        artist: MprisService.artist
        title: MprisService.title

        visible: root.musicPlaying
    }
}
