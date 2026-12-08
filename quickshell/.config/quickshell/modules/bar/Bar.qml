import Quickshell
import QtQuick

import "."

Scope {
  id: root
  property var dashboardController
  property var rofiLauncher
  property var panelWindow: null

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: barWindow
      required property var modelData
      screen: modelData

      Component.onCompleted: {
        if (!root.panelWindow)
          root.panelWindow = barWindow
      }

      anchors {
        top: true
        left: true
        right: true
      }
      
      implicitHeight: 30
      color: "transparent"

      Item {
        id: barContent
        anchors.fill: parent
        opacity: dashboardController.opened ? 0 : 1
        enabled: !dashboardController.opened

        Behavior on opacity {
          NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
          }
        }

        CenterWidget {
          id: centerWidget
          anchors.centerIn: parent
          dashboardController: root.dashboardController
          rofiLauncher: root.rofiLauncher
          panelWindow: barWindow
        }

        StatusWidget {
          anchors {
            top: parent.top
            right: parent.right
          }
        }
      }
    }
  }
}
