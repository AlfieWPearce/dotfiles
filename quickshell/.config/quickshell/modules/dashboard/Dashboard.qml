import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

import "../../theme"
import "pages"

Scope {
    id: dashboard

    property var anchorWindow: null
    property var rofiController: null
    property real originWidth: 180
    property real originHeight: 38
    property int currentPage: 0
    property bool opened: false

    readonly property real minimumTabsWidth: pages.length * 88
        + (pages.length - 1) * 8

    readonly property var pages: [
        "Home",
        "Kanban",
        "Settings"
    ]

    function openPage(index) {
        if (index < 0 || index >= pages.length)
            return

        currentPage = index
        requestOpen()
    }

    function toggle() {
        if (opened)
            opened = false
        else
            requestOpen()
    }

    function requestOpen() {
        if (rofiController)
            rofiController.closeForDashboard()
        else
            opened = true
    }

    function toggleFromWindow(window, width, height) {
        if (window)
            anchorWindow = window

        originWidth = Math.max(width, 1)
        originHeight = Math.max(height, 1)
        toggle()
    }

    // IPC commands
    IpcHandler {
        target: "dashboard"

        function toggle() {
            dashboard.toggle()
        }

        function home() {
            dashboard.openPage(0)
        }

        function kanban() {
            dashboard.openPage(1)
        }

        function settings() {
            dashboard.openPage(2)
        }

        function close() {
            dashboard.opened = false
        }
    }

    PanelWindow {
        id: dashboardWindow
        screen: dashboard.anchorWindow
            ? dashboard.anchorWindow.screen : Quickshell.screens[0]
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: dashboard.opened
            ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        visible: dashboard.opened || overlay.progress > 0.001
        color: "transparent"

        Item {
          id: overlay
          anchors.fill: parent
          property real progress: dashboard.opened ? 1 : 0

          Behavior on progress {
              NumberAnimation {
                  duration: 260
                  easing.type: Easing.InOutCubic
              }
          }

          Rectangle {
              anchors.fill: parent
              color: "black"
              opacity: 0.45 * overlay.progress
          }

          MouseArea {
              anchors.fill: parent
              enabled: dashboard.opened || overlay.progress > 0.001
              acceptedButtons: Qt.AllButtons
              onClicked: {
                  if (dashboard.opened)
                      dashboard.opened = false
              }
          }

          Shortcut {
              sequence: "Escape"
              enabled: dashboard.opened
              onActivated: dashboard.opened = false
          }

          Rectangle {
              id: dashboardSurface

              width: dashboard.originWidth
                  + (Math.min(parent.width,
                      Math.max(dashboard.minimumTabsWidth,
                          dashboard.currentPage === 0
                              ? homePage.implicitWidth
                              : dashboard.currentPage === 1
                                  ? kanbanPage.implicitWidth
                                  : settingsPage.implicitWidth) + 36)
                      - dashboard.originWidth) * overlay.progress
              height: dashboard.originHeight
                  + (dashboardLayout.implicitHeight + 18
                      - dashboard.originHeight) * overlay.progress
              x: (parent.width - width) / 2
              y: ((30 - dashboard.originHeight) / 2) * (1 - overlay.progress)
              clip: true
              color: Theme.background
              radius: Theme.radiusMedium
                  + (Theme.radiusLarge - Theme.radiusMedium) * overlay.progress
              topLeftRadius: Theme.radiusMedium * (1 - overlay.progress)
              topRightRadius: Theme.radiusMedium * (1 - overlay.progress)

              MouseArea {
                  anchors.fill: parent
                  acceptedButtons: Qt.AllButtons
              }

              ColumnLayout {
                  id: dashboardLayout
                  anchors.fill: parent
                  anchors.margins: 18
                  anchors.topMargin: 0
                  spacing: 12
                  opacity: Math.max(0, (overlay.progress - 0.4) / 0.6)
                  enabled: dashboard.opened && overlay.progress > 0.95

                  RowLayout {
                      Layout.fillWidth: true
                      Layout.preferredHeight: 30
                      spacing: 8

                      Repeater {
                          model: dashboard.pages

                          delegate: Rectangle {
                              required property int index
                              required property string modelData

                              Layout.fillWidth: true
                              Layout.fillHeight: true
                              Layout.minimumWidth: 88

                              radius: 8
                              color: Theme.background

                              Rectangle {
                                  anchors {
                                      bottom: parent.bottom
                                      left: parent.left
                                      right: parent.right
                                  }
                                  height: 2
                                  color: Theme.backgroundSecondary
                                  visible: dashboard.currentPage === index
                              }

                              Text {
                                  anchors.centerIn: parent
                                  text: modelData

                                  color: Theme.textPrimary
                                  font.pixelSize: Theme.fontLarge
                                  font.weight: Font.Medium
                                  font.family: Theme.fontFamily
                                  font.bold: dashboard.currentPage === index
                              }

                              MouseArea {
                                  anchors.fill: parent
                                  onClicked: dashboard.currentPage = index
                                  cursorShape: Qt.PointingHandCursor
                              }
                          }
                      }
                  }

                  Item {
                      Layout.fillWidth: true
                      Layout.preferredHeight: implicitHeight
                      implicitHeight: dashboard.currentPage === 0
                          ? homePage.implicitHeight
                          : dashboard.currentPage === 1
                              ? kanbanPage.implicitHeight
                              : settingsPage.implicitHeight

                      Rectangle {
                          anchors.fill: parent
                          radius: 12
                          color: Theme.background

                          StackLayout {
                              anchors.fill: parent
                              currentIndex: dashboard.currentPage

                              Home {
                                  id: homePage
                              }
                              Kanban {
                                  id: kanbanPage
                              }
                              Settings {
                                  id: settingsPage
                              }
                          }
                      }
                  }
              }
            }
        }
    }
}
