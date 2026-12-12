//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

import QtQuick
import Quickshell
import Quickshell.Io
import "modules"
import "modules/bar"
import "modules/dashboard"
import "services"

ShellRoot {
    IpcHandler {
      target: "media"

      function stop() {
        MprisService.stop()
      }
    }

    Bar {
      id: bar
      dashboardController: dashboard
      rofiLauncher: rofiController
      quickNoteController: quickNoteController
    }
    Dashboard {
      id: dashboard
      anchorWindow: bar.panelWindow
      rofiController: rofiController
    }

    QuickNote {
      id: quickNoteController
      anchorWindow: bar.panelWindow
    }

    RofiLauncher {
      id: rofiController
      anchorWindow: bar.panelWindow
      dashboardController: dashboard
    }
}
