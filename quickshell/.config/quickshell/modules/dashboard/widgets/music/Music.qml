import "../../../../theme"
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris

Item {
    id: root

    property bool showPlayerName: true
    property bool showProgress: true
    readonly property var players: Mpris.players.values
    readonly property var player: {
        const list = players;
        if (list.length === 0)
            return null;

        // Prefer a player which is currently playing.
        for (let i = 0; i < list.length; i++) {
            if (list[i].isPlaying)
                return list[i];

        }
        // Otherwise use the first available player.
        return list[0];
    }
    readonly property bool hasPlayer: player !== null
    readonly property real duration: hasPlayer && player.lengthSupported ? player.length : 0
    readonly property real position: hasPlayer ? player.position : 0
    readonly property real progress: duration > 0 ? Math.max(0, Math.min(1, position / duration)) : 0

    function formatTime(seconds) {
        seconds = Math.max(0, Math.floor(seconds));
        const minutes = Math.floor(seconds / 60);
        const remaining = seconds % 60;
        return minutes + ":" + String(remaining).padStart(2, "0");
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.hasPlayer && root.player.isPlaying
        onTriggered: {
            if (root.hasPlayer) {
                root.player.positionChanged();
                progressRing.requestPaint();
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacingSmall

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.spacingMedium

            Rectangle {
                property real progress: root.progress

                Layout.preferredWidth: 100
                Layout.preferredHeight: 100
                radius: Theme.radiusMedium
                color: Theme.background
                clip: true

                // Circular progress ring
                Canvas {
                    id: progressRing

                    anchors.fill: parent
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        const centre = width / 2;
                        const radius = (Math.min(width, height) / 2) - 3;
                        // Arc geometry
                        const startAngle = 135 * Math.PI / 180;
                        const totalAngle = 270 * Math.PI / 180;
                        const endAngle = startAngle + totalAngle * root.progress;
                        // Background track
                        ctx.beginPath();
                        ctx.arc(centre, centre, radius, startAngle, startAngle + totalAngle, false);
                        ctx.lineWidth = 3;
                        ctx.lineCap = "round";
                        ctx.strokeStyle = Qt.rgba(Theme.textPrimary.r, Theme.textPrimary.g, Theme.textPrimary.b, 0.2);
                        ctx.stroke();
                        // Playback progress
                        ctx.beginPath();
                        ctx.arc(centre, centre, radius, startAngle, endAngle, false);
                        ctx.lineWidth = 3;
                        ctx.lineCap = "round";
                        ctx.strokeStyle = Qt.rgba(Theme.textPrimary.r, Theme.textPrimary.g, Theme.textPrimary.b, 0.85);
                        ctx.stroke();
                    }
                }

                // Record body
                Rectangle {
                    id: recordBody

                    anchors.centerIn: parent
                    width: parent.width - 12
                    height: parent.height - 12
                    radius: width / 2
                    color: "#171717"
                    clip: true

                    // Album artwork
                    Image {
                        id: coverImage

                        anchors.fill: parent
                        source: root.hasPlayer ? root.player.trackArtUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        // The image is displayed through OpacityMask instead.
                        visible: false
                    }

                    // Circular artwork mask
                    OpacityMask {
                        anchors.fill: parent
                        source: coverImage
                        visible: coverImage.status === Image.Ready

                        maskSource: Item {
                            width: recordBody.width
                            height: recordBody.height

                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                color: "white"
                            }

                        }

                    }

                    // Fallback when no artwork is available
                    Text {
                        anchors.centerIn: parent
                        visible: coverImage.status !== Image.Ready
                        text: "♫"
                        color: Theme.textPrimary
                        opacity: 0.5
                        font.pixelSize: 36
                    }

                    // Centre spindle
                    Rectangle {
                        anchors.centerIn: parent
                        width: 9
                        height: 9
                        radius: width / 2
                        color: "#171717"
                        border.width: 2
                        border.color: "#aaaaaa"
                    }

                }

            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 4

                Text {
                    Layout.fillWidth: true
                    text: root.hasPlayer ? root.player.trackTitle || "Unknown title" : "Nothing playing"
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontMedium
                    font.weight: Font.Bold
                    font.family: Theme.fontFamily
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                }

                Text {
                    Layout.fillWidth: true
                    text: root.hasPlayer ? root.player.trackArtist || "Unknown artist" : "Play something to begin"
                    color: Theme.textPrimary
                    opacity: 0.6
                    font.pixelSize: 11
                    font.family: Theme.fontFamily
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.showPlayerName && root.hasPlayer
                    text: root.player.identity
                    color: Theme.textPrimary
                    opacity: 0.4
                    font.pixelSize: 9
                    font.family: Theme.fontFamily
                    elide: Text.ElideRight
                }

            }

        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            visible: root.showProgress && root.hasPlayer && root.player.lengthSupported

            Rectangle {
                id: progressTrack

                Layout.fillWidth: true
                height: 5
                radius: 3
                color: Theme.background

                Rectangle {
                    width: progressTrack.width * root.progress
                    height: parent.height
                    radius: 3
                    color: Theme.textPrimary
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: root.player && root.player.canSeek && root.player.positionSupported
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: (mouse) => {
                        const fraction = Math.max(0, Math.min(1, mouse.x / width));
                        root.player.position = fraction * root.duration;
                        root.player.positionChanged();
                    }
                }

            }

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: root.formatTime(root.position)
                    color: Theme.textPrimary
                    opacity: 0.5
                    font.pixelSize: 9
                    font.family: Theme.fontFamily
                }

                Item {
                    Layout.fillWidth: true
                }

                Text {
                    text: root.formatTime(root.duration)
                    color: Theme.textPrimary
                    opacity: 0.5
                    font.pixelSize: 9
                    font.family: Theme.fontFamily
                }

            }

        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 34

            Item {
                Layout.fillWidth: true
            }

            // Previous
            Text {
                text: "󰒮"
                color: root.hasPlayer && root.player.canGoPrevious ? Theme.textPrimary : Theme.textPrimary
                opacity: root.hasPlayer && root.player.canGoPrevious ? 1 : 0.3
                font.pixelSize: 20
                font.family: "Symbols Nerd Font"

                MouseArea {
                    anchors.fill: parent
                    enabled: root.hasPlayer && root.player.canGoPrevious
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.player.previous()
                }

            }

            Item {
                Layout.preferredWidth: Theme.spacingMedium
            }

            // Play / Pause
            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 17
                color: Theme.background

                Text {
                    anchors.centerIn: parent
                    text: root.hasPlayer && root.player.isPlaying ? "󰏤" : "󰐊"
                    color: Theme.textPrimary
                    font.pixelSize: 19
                    font.family: "Symbols Nerd Font"
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: root.hasPlayer && root.player.canTogglePlaying
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.player.togglePlaying()
                }

            }

            Item {
                Layout.preferredWidth: Theme.spacingMedium
            }

            // Next
            Text {
                text: "󰒭"
                color: Theme.textPrimary
                opacity: root.hasPlayer && root.player.canGoNext ? 1 : 0.3
                font.pixelSize: 20
                font.family: "Symbols Nerd Font"

                MouseArea {
                    anchors.fill: parent
                    enabled: root.hasPlayer && root.player.canGoNext
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.player.next()
                }

            }

            Item {
                Layout.fillWidth: true
            }

        }

    }

}
