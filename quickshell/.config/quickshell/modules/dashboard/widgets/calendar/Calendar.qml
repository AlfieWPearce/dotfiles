import "../../../../theme"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    // --------------------------------------------------
    // Configuration
    // --------------------------------------------------
    // --------------------------------------------------
    // State
    // --------------------------------------------------
    // --------------------------------------------------
    // Date helpers
    // --------------------------------------------------
    // --------------------------------------------------
    // Event helpers
    // --------------------------------------------------
    // --------------------------------------------------
    // Month navigation
    // --------------------------------------------------
    // --------------------------------------------------
    // Backend
    // --------------------------------------------------
    // --------------------------------------------------
    // Main layout
    // --------------------------------------------------

    id: root

    // Change this to the Python executable in your venv.
    // Example: "/path/to/calendar/.venv/bin/python"
    property string pythonExecutable: "python3"
    property string backendScript: Qt.resolvedUrl("backend/google_calendar.py").toString().replace("file://", "")
    property int eventLimit: 100
    property date displayedMonth: new Date()
    property date selectedDate: new Date()
    property var events: []
    property bool loading: false
    property string errorMessage: ""
    readonly property var monthNames: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    readonly property var weekdayNames: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    readonly property int year: displayedMonth.getFullYear()
    readonly property int month: displayedMonth.getMonth()
    // JavaScript Sunday = 0.
    // Convert to Monday = 0, Sunday = 6.
    readonly property int firstWeekday: (new Date(year, month, 1).getDay() + 6) % 7
    readonly property int daysInMonth: new Date(year, month + 1, 0).getDate()
    readonly property bool selectedIsToday: sameDate(selectedDate, new Date())

    function sameDate(a, b) {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    function dateKey(date) {
        return date.getFullYear() + "-" + String(date.getMonth() + 1).padStart(2, "0") + "-" + String(date.getDate()).padStart(2, "0");
    }

    function parseEventDate(value) {
        if (!value)
            return null;

        // All-day events use YYYY-MM-DD.
        var match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(value);
        if (match)
            return new Date(Number(match[1]), Number(match[2]) - 1, Number(match[3]));

        // Timed events contain an ISO datetime.
        return new Date(value);
    }

    function eventOccursOnDate(event, date) {
        var start = parseEventDate(event.start);
        var end = parseEventDate(event.end);
        if (!start || !end || isNaN(start.getTime()) || isNaN(end.getTime()))
            return false;

        var dayStart = new Date(date.getFullYear(), date.getMonth(), date.getDate());
        var dayEnd = new Date(date.getFullYear(), date.getMonth(), date.getDate() + 1);
        // Events overlap the selected day's midnight boundaries.
        return start < dayEnd && end > dayStart;
    }

    function eventsForDate(date) {
        var result = [];
        for (var i = 0; i < events.length; i++) {
            if (eventOccursOnDate(events[i], date))
                result.push(events[i]);

        }
        result.sort(function(a, b) {
            if (a.allDay && !b.allDay)
                return -1;

            if (!a.allDay && b.allDay)
                return 1;

            return parseEventDate(a.start) - parseEventDate(b.start);
        });
        return result;
    }

    function coloursForDate(date) {
        var result = [];
        var dayEvents = eventsForDate(date);
        for (var i = 0; i < dayEvents.length; i++) {
            var colour = dayEvents[i].colour || dayEvents[i].color || "#818cf8";
            if (result.indexOf(colour) === -1)
                result.push(colour);

        }
        return result;
    }

    function formatTime(value) {
        var date = parseEventDate(value);
        if (!date || isNaN(date.getTime()))
            return "";

        return String(date.getHours()).padStart(2, "0") + ":" + String(date.getMinutes()).padStart(2, "0");
    }

    function eventTimeLabel(event) {
        if (event.allDay)
            return "All day";

        return formatTime(event.start) + " – " + formatTime(event.end);
    }

    function upcomingEvents() {
        var now = new Date();
        var result = [];
        for (var i = 0; i < events.length; i++) {
            var end = parseEventDate(events[i].end);
            if (end && !isNaN(end.getTime()) && end > now)
                result.push(events[i]);
        }
        result.sort(function(a, b) {
            return parseEventDate(a.start) - parseEventDate(b.start);
        });
        return result.slice(0, eventLimit);
    }

    function upcomingEventDateLabel(event) {
        var start = parseEventDate(event.start);
        if (!start || isNaN(start.getTime()))
            return "";
        return start.toLocaleDateString(Qt.locale(), "ddd, d MMM") + " · " + eventTimeLabel(event);
    }

    function changeMonth(offset) {
        var newMonth = new Date(year, month + offset, 1);
        var newDay = Math.min(selectedDate.getDate(), new Date(newMonth.getFullYear(), newMonth.getMonth() + 1, 0).getDate());
        displayedMonth = newMonth;
        selectedDate = new Date(newMonth.getFullYear(), newMonth.getMonth(), newDay);
    }

    function selectDay(day) {
        if (day < 1 || day > daysInMonth)
            return ;

        selectedDate = new Date(year, month, day);
    }

    function goToToday() {
        var today = new Date();
        displayedMonth = new Date(today.getFullYear(), today.getMonth(), 1);
        selectedDate = today;
    }

    function refresh() {
        if (backendProcess.running)
            backendProcess.running = false;

        loading = true;
        errorMessage = "";
        backendTimeout.restart();
        backendProcess.command = [pythonExecutable, backendScript, "month", "--year", String(year), "--month", String(month + 1)];
        backendProcess.running = true;
    }

    function handleBackendResponse() {
        if (!loading)
            return;

        try {
            var response = JSON.parse(stdoutCollector.text);
            if (response.success === false) {
                errorMessage = response.error || "Calendar backend error";
                events = [];
            } else if (Array.isArray(response.events)) {
                events = response.events;
            } else {
                errorMessage = "Calendar backend returned an invalid response";
                events = [];
            }
        } catch (error) {
            errorMessage = "Could not read calendar response: " + error;
            events = [];
        }

        loading = false;
        backendTimeout.stop();
    }

    Component.onCompleted: refresh()
    onDisplayedMonthChanged: refresh()

    Timer {
        id: backendTimeout

        interval: 30000
        repeat: false
        onTriggered: {
            if (backendProcess.running) {
                root.errorMessage = "Calendar request timed out";
                root.events = [];
                root.loading = false;
                backendProcess.running = false;
            }
        }
    }

    Process {
        id: backendProcess

        command: []
        onExited: function(exitCode) {
            if (exitCode !== 0) {
                if (root.errorMessage !== "Calendar request timed out")
                    root.errorMessage = stderrCollector.text || "Calendar backend exited with an error";
                root.events = [];
                root.loading = false;
                backendTimeout.stop();
            } else {
                root.handleBackendResponse();
            }
        }

        stdout: StdioCollector {
            id: stdoutCollector

            onStreamFinished: root.handleBackendResponse()
        }

        stderr: StdioCollector {
            id: stderrCollector
        }

    }

    ColumnLayout {
        // ----------------------------------------------
        // Month header
        // ----------------------------------------------
        // ----------------------------------------------
        // Weekday headings
        // ----------------------------------------------
        // ----------------------------------------------
        // Calendar grid
        // ----------------------------------------------
        // ----------------------------------------------
        // Upcoming events
        // ----------------------------------------------
        // ----------------------------------------------
        // Event list
        // ----------------------------------------------
        // ----------------------------------------------
        // Refresh control
        // ----------------------------------------------

        anchors.fill: parent
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 34

            Text {
                text: root.monthNames[root.month] + " " + root.year
                color: Theme.textPrimary
                font.pixelSize: Theme.fontLarge
                font.weight: Font.Bold
                font.family: Theme.fontFamily
                Layout.fillWidth: true
            }

            Rectangle {
                width: 28
                height: 28
                radius: 7
                color: previousMouse.containsMouse ? Theme.backgroundSecondary : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "‹"
                    color: Theme.textPrimary
                    font.pixelSize: 22
                }

                MouseArea {
                    id: previousMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.changeMonth(-1)
                }

            }

            Rectangle {
                width: 28
                height: 28
                radius: 7
                color: nextMouse.containsMouse ? Theme.backgroundSecondary : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "›"
                    color: Theme.textPrimary
                    font.pixelSize: 22
                }

                MouseArea {
                    id: nextMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.changeMonth(1)
                }

            }

            Rectangle {
                width: 48
                height: 26
                radius: 6
                color: todayMouse.containsMouse ? Theme.backgroundSecondary : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "Today"
                    color: Theme.textPrimary
                    font.pixelSize: 11
                    font.family: Theme.fontFamily
                }

                MouseArea {
                    id: todayMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goToToday()
                }

            }

        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.spacingLarge

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 8

                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    columnSpacing: 3

                    Repeater {
                        model: root.weekdayNames

                        delegate: Text {
                            required property string modelData

                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData
                            color: Theme.textPrimary
                            opacity: 0.55
                            font.pixelSize: 11
                            font.family: Theme.fontFamily
                        }
                    }
                }

                GridLayout {
                    id: calendarGrid

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 7
                    columnSpacing: 3
                    rowSpacing: 3

                    Repeater {
                        model: 42

                        delegate: Item {
                            id: dayCell

                            required property int index
                            readonly property int dayNumber: index - root.firstWeekday + 1
                            readonly property bool inMonth: dayNumber >= 1 && dayNumber <= root.daysInMonth
                            readonly property date cellDate: new Date(root.year, root.month, dayNumber)
                            readonly property bool isToday: inMonth && root.sameDate(cellDate, new Date())
                            readonly property bool isSelected: inMonth && root.sameDate(cellDate, root.selectedDate)
                            readonly property var dayColours: inMonth ? root.coloursForDate(cellDate) : []

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 32

                            Rectangle {
                                anchors.fill: parent
                                radius: 7
                                color: dayCell.isSelected ? Theme.backgroundSecondary : "transparent"
                                border.width: dayCell.isToday ? 1 : 0
                                border.color: Theme.textPrimary
                                opacity: dayCell.inMonth ? 1 : 0

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.top: parent.top
                                    anchors.topMargin: 3
                                    text: dayCell.inMonth ? String(dayCell.dayNumber) : ""
                                    color: Theme.textPrimary
                                    font.pixelSize: 12
                                    font.family: Theme.fontFamily
                                    font.weight: dayCell.isSelected ? Font.Bold : Font.Normal
                                }

                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 3
                                    spacing: 3

                                    Repeater {
                                        model: dayCell.dayColours.slice(0, 4)

                                        delegate: Rectangle {
                                            required property string modelData

                                            width: 5
                                            height: 5
                                            radius: 3
                                            color: modelData
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: dayCell.inMonth
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectDay(dayCell.dayNumber)
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                color: Theme.backgroundSecondary
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true

                    ColumnLayout {
                        spacing: 2
                        Layout.fillWidth: true

                        Text {
                            text: "Upcoming events"
                            color: Theme.textPrimary
                            font.pixelSize: 14
                            font.weight: Font.Bold
                            font.family: Theme.fontFamily
                        }

                        Text {
                            text: root.monthNames[root.month] + " " + root.year
                            color: Theme.textPrimary
                            opacity: 0.55
                            font.pixelSize: 10
                            font.family: Theme.fontFamily
                        }
                    }

                    Text {
                        text: root.upcomingEvents().length + " events"
                        color: Theme.textPrimary
                        opacity: 0.6
                        font.pixelSize: 11
                        font.family: Theme.fontFamily
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Text {
                        anchors.centerIn: parent
                        visible: root.loading
                        text: "Loading calendar..."
                        color: Theme.textPrimary
                        opacity: 0.6
                        font.pixelSize: 12
                        font.family: Theme.fontFamily
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !root.loading && root.errorMessage.length > 0
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: root.errorMessage
                        color: "#e87979"
                        font.pixelSize: 11
                        font.family: Theme.fontFamily
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !root.loading && root.errorMessage.length === 0 && root.upcomingEvents().length === 0
                        text: "No upcoming events this month"
                        color: Theme.textPrimary
                        opacity: 0.5
                        font.pixelSize: 12
                        font.family: Theme.fontFamily
                    }

                    ListView {
                        id: eventList

                        anchors.fill: parent
                        clip: true
                        spacing: 6
                        visible: !root.loading && root.errorMessage.length === 0
                        model: root.upcomingEvents()

                        delegate: Rectangle {
                            required property var modelData

                            width: eventList.width
                            height: 48
                            radius: 8
                            color: Theme.backgroundSecondary

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9
                                anchors.rightMargin: 9
                                spacing: 9

                                Rectangle {
                                    Layout.preferredWidth: 3
                                    Layout.fillHeight: true
                                    Layout.topMargin: 9
                                    Layout.bottomMargin: 9
                                    radius: 2
                                    color: modelData.colour || modelData.color || "#818cf8"
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.title || "(No title)"
                                        color: Theme.textPrimary
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        font.family: Theme.fontFamily
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.upcomingEventDateLabel(modelData) + " · " + (modelData.calendarName || "Calendar")
                                        color: Theme.textPrimary
                                        opacity: 0.55
                                        font.pixelSize: 10
                                        font.family: Theme.fontFamily
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 20

            Item {
                Layout.fillWidth: true
            }

            Text {
                text: "↻  Refresh"
                color: Theme.textPrimary
                opacity: refreshMouse.containsMouse ? 1 : 0.55
                font.pixelSize: 10
                font.family: Theme.fontFamily

                MouseArea {
                    id: refreshMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.refresh()
                }

            }

        }

    }

}
