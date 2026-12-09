import "../../../theme"
import "../widgets/calendar" as CalendarWidget
import "../widgets/music" as MusicWidget
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    implicitWidth: widgets.implicitWidth
    implicitHeight: widgets.implicitHeight

    RowLayout {
        id: widgets

        spacing: Theme.spacingMedium

        anchors {
            top: parent.top
            right: parent.right
        }

        Rectangle {
            Layout.preferredWidth: 88
            Layout.preferredHeight: 220
            radius: Theme.radiusLarge
            color: Theme.backgroundSecondary

            Column {
                anchors.centerIn: parent
                spacing: 2

                Text {
                    text: Qt.formatDateTime(clock.currentTime, "HH")
                    color: Theme.textPrimary
                    font.pixelSize: 48
                    font.weight: Font.Bold
                    font.family: Theme.fontFamily
                }

                Text {
                    text: Qt.formatDateTime(clock.currentTime, "mm")
                    color: Theme.textPrimary
                    font.pixelSize: 48
                    font.weight: Font.Bold
                    font.family: Theme.fontFamily
                }

            }

            Timer {
                id: clock

                property date currentTime: new Date()

                interval: 1000
                repeat: true
                running: true
                onTriggered: currentTime = new Date()
            }

        }

        Rectangle {
            Layout.preferredWidth: 250
            Layout.preferredHeight: 220
            radius: Theme.radiusLarge
            color: Theme.backgroundSecondary
            visible: musicWidget.hasMusic

            MusicWidget.Music {
                id: musicWidget
                anchors.fill: parent
                anchors.margins: Theme.spacingMedium
            }

        }

        Rectangle {
            Layout.preferredWidth: 460
            Layout.preferredHeight: 220
            radius: Theme.radiusLarge
            color: Theme.backgroundSecondary

            CalendarWidget.Calendar {
                anchors.fill: parent
                anchors.margins: Theme.spacingMedium
                pythonExecutable: Qt.resolvedUrl("../widgets/calendar/.venv/bin/python").toString().replace("file://", "")
            }

        }

    }

}
