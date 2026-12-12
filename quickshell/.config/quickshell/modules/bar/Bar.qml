import "."
import QtQuick
import Quickshell

Scope {
    id: root

    property var dashboardController
    property var rofiLauncher
    property var quickNoteController
    property var panelWindow: null

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: barWindow

            required property var modelData

            screen: modelData
            Component.onCompleted: {
                if (!root.panelWindow)
                    root.panelWindow = barWindow;

            }
            implicitHeight: 30
            color: "transparent"

            anchors {
                top: true
                left: true
                right: true
            }

            Item {
                id: barContent

                anchors.fill: parent
                opacity: dashboardController.opened ? 0 : 1
                enabled: !dashboardController.opened

                CenterWidget {
                    id: centerWidget

                    anchors.centerIn: parent
                    dashboardController: root.dashboardController
                    rofiLauncher: root.rofiLauncher
                    quickNoteController: root.quickNoteController
                    panelWindow: barWindow
                }

                StatusWidget {
                    anchors {
                        top: parent.top
                        right: parent.right
                    }

                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }

                }

            }

        }

    }

}
