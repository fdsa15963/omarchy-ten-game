import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.Commons as Commons
import qs.Ui as Ui
import "Game.js" as Game

Ui.Panel {
    id: root
    moduleName: "io.github.fdsa15963.ten-game"
    implicitWidth: icon.implicitWidth
    implicitHeight: icon.implicitHeight

    property var game: null
    property int selected: 0

    property var nextGame: null
    property var frames: []
    property var frame: null
    property int frameIndex: 0
    readonly property bool playing: nextGame !== null
    readonly property int mergeMs: Commons.Style.duration(235)
    readonly property int fallMs: Commons.Style.duration(265)
    readonly property int popUpMs: Commons.Style.duration(65)
    readonly property int popDownMs: Commons.Style.duration(100)

    onOpenedChanged: {
        if (opened) {
            tilePalette.reload()
            if (!game)
                game = Game.start()
        } else if (playing) {
            finishMove()
        }
    }

    function play(index) {
        if (!game || playing)
            return
        selected = index
        const moveFrames = []
        const result = Game.play(game, index, Math.random, moveFrames)
        if (!moveFrames.length || Commons.Style.duration(1) === 0) {
            game = result
            return
        }
        frames = moveFrames
        nextGame = result
        frameIndex = 0
        advanceFrame()
    }

    function advanceFrame() {
        if (frameIndex >= frames.length) {
            finishMove()
            return
        }
        frame = frames[frameIndex++]
        if (frame.kind === "fall") {
            scoreEffect.createObject(board, {
                cell: frame.target,
                points: frame.points
            })
        }
        phaseTimer.interval = frame.kind === "merge" ? mergeMs
            : fallMs + popUpMs + popDownMs
        phaseTimer.restart()
    }

    function finishMove() {
        phaseTimer.stop()
        game = nextGame
        nextGame = null
        frame = null
        frames = []
    }

    Timer {
        id: phaseTimer
        onTriggered: root.advanceFrame()
    }

    TilePalette { id: tilePalette }

    Commons.Translations {
        id: strings
        directory: Qt.resolvedUrl("i18n")
    }

    component Label: Text {
        textFormat: Text.PlainText
        color: Commons.Color.foreground
        font.family: Commons.Style.font.family
        font.pixelSize: Commons.Style.font.body
    }

    component TileFace: Rectangle {
        id: face
        property int value: 0
        property bool highlighted: false
        radius: Commons.Style.cornerRadius
        color: tilePalette.swatch(value)
        border.width: highlighted ? 2 : 0
        border.color: tilePalette.ink(color)

        Label {
            anchors.centerIn: parent
            text: face.value ? Commons.I18n.formatNumber(face.value) : ""
            color: tilePalette.ink(face.color)
            font.pixelSize: Commons.Style.space(23)
            font.bold: true
        }
    }

    Ui.BarIconButton {
        id: icon
        anchors.fill: parent
        bar: root.bar
        text: "10"
        active: root.opened
        tooltipText: "Ten Game"
        onPressed: root.toggle()
    }

    Ui.KeyboardPanel {
        id: panel
        owner: root
        bar: root.bar
        anchorItem: icon
        open: root.opened
        padding: Commons.Style.space(14)
        focusTarget: controls
        contentWidth: fittedContentWidth(Commons.Style.space(320) + verticalContentInset)
        contentHeight: fittedContentHeight(content.implicitHeight)

        Flickable {
            id: controls
            anchors.fill: parent
            clip: true
            contentWidth: width
            contentHeight: content.implicitHeight
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height

            function revealSelection() {
                if (!interactive)
                    return
                const top = board.y + board.tileY(root.selected)
                const bottom = top + board.tileSize
                if (bottom > contentY + height)
                    contentY = Math.min(contentHeight - height, bottom - height)
                if (top < contentY)
                    contentY = top
            }

            Keys.onPressed: function(event) {
                const previous = root.selected
                const row = Math.floor(previous / Game.size)
                const col = previous % Game.size
                switch (event.key) {
                case Qt.Key_Left: if (col > 0) root.selected--; break
                case Qt.Key_Right: if (col < Game.size - 1) root.selected++; break
                case Qt.Key_Up: if (row > 0) root.selected -= Game.size; break
                case Qt.Key_Down: if (row < Game.size - 1) root.selected += Game.size; break
                case Qt.Key_Return:
                case Qt.Key_Enter:
                case Qt.Key_Space: if (!event.isAutoRepeat) root.play(root.selected); break
                case Qt.Key_Escape: root.close(); break
                default: return
                }
                if (root.selected !== previous)
                    controls.revealSelection()
                event.accepted = true
            }

            ColumnLayout {
                id: content
                width: controls.width
                spacing: Commons.Style.space(10)

                RowLayout {
                    Layout.fillWidth: true

                    Item {
                        Layout.fillWidth: true
                        implicitWidth: hearts.implicitWidth
                        implicitHeight: hearts.implicitHeight

                        Row {
                            id: hearts
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Commons.Style.space(3)

                            readonly property int remaining: root.frame?.life ?? root.game?.life ?? Game.maxLife
                            Accessible.role: Accessible.StaticText
                            Accessible.name: strings.t("life").arg(Commons.I18n.formatNumber(remaining))

                            Repeater {
                                model: Game.maxLife

                                Item {
                                    id: heart
                                    required property int index
                                    readonly property bool filled: index < hearts.remaining
                                    width: Commons.Style.space(18)
                                    height: width
                                    Accessible.ignored: true

                                    Shape {
                                        anchors.centerIn: parent
                                        width: 24
                                        height: 24
                                        scale: heart.width / width

                                        ShapePath {
                                            strokeColor: Commons.Color.urgent
                                            strokeWidth: 1.7
                                            joinStyle: ShapePath.RoundJoin
                                            fillColor: heart.filled ? Commons.Color.urgent : "transparent"

                                            PathSvg {
                                                path: "M 12 21 C 10 19 2.5 14 2.5 8.8 C 2.5 3 9 2 12 6.7 C 15 2 21.5 3 21.5 8.8 C 21.5 14 14 19 12 21 Z"
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Label {
                        text: strings.t("score").arg(Commons.I18n.formatNumber(root.frame?.score ?? root.game?.score ?? 0))
                    }
                    Ui.Button {
                        text: strings.t("new")
                        bordered: true
                        enabled: !root.playing
                        onClicked: {
                            root.game = Game.start()
                            root.selected = 0
                            controls.contentY = 0
                            controls.forceActiveFocus()
                        }
                    }
                }

                Item {
                    id: board
                    Layout.fillWidth: true
                    Layout.preferredHeight: width
                    clip: true
                    LayoutMirroring.enabled: false

                    readonly property real gap: Commons.Style.space(5)
                    readonly property real pitch: (width + gap) / Game.size
                    readonly property real tileSize: Math.max(1, pitch - gap)

                    function tileX(cell) { return ((cell % Game.size + Game.size) % Game.size) * pitch }
                    function tileY(cell) { return Math.floor(cell / Game.size) * pitch }

                    Component {
                        id: scoreEffect

                        Label {
                            id: pointsLabel
                            required property int cell
                            required property int points
                            readonly property real landingY: board.tileY(cell) + board.tileSize * 0.16
                            readonly property real endY: Math.max(0, landingY - Commons.Style.space(21))
                            x: Math.max(0, Math.min(board.width - width,
                                board.tileX(cell) + (board.tileSize - width) / 2))
                            y: landingY + Commons.Style.space(8)
                            z: 2
                            opacity: 0
                            text: "+" + Commons.I18n.formatNumber(points)
                            color: Commons.Color.accent
                            font.bold: true
                            font.pixelSize: Commons.Style.space(22)

                            SequentialAnimation {
                                running: true
                                onFinished: pointsLabel.destroy()
                                ParallelAnimation {
                                    NumberAnimation {
                                        target: pointsLabel; property: "opacity"; to: 1
                                        duration: Commons.Style.duration(75)
                                    }
                                    NumberAnimation {
                                        target: pointsLabel; property: "y"; to: pointsLabel.landingY
                                        duration: Commons.Style.duration(75)
                                        easing.type: Easing.OutCubic
                                    }
                                }
                                PauseAnimation { duration: Commons.Style.duration(95) }
                                ParallelAnimation {
                                    NumberAnimation {
                                        target: pointsLabel; property: "opacity"; to: 0
                                        duration: Commons.Style.duration(240)
                                    }
                                    NumberAnimation {
                                        target: pointsLabel; property: "y"; to: pointsLabel.endY
                                        duration: Commons.Style.duration(240)
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }
                        }
                    }

                    Repeater {
                        model: Game.size * Game.size

                        Rectangle {
                            id: cell
                            required property int index
                            readonly property int value: root.game?.board[index] ?? 0
                            readonly property bool playable: root.game && !root.playing && !root.game.result && value < 9
                            x: board.tileX(index)
                            y: board.tileY(index)
                            width: board.tileSize
                            height: width
                            radius: Commons.Style.cornerRadius
                            color: Commons.Style.hoverFill

                            TileFace {
                                anchors.fill: parent
                                value: cell.value
                                visible: !root.playing && value > 0
                                highlighted: root.selected === cell.index || pointer.containsMouse
                            }

                            MouseArea {
                                id: pointer
                                anchors.fill: parent
                                enabled: cell.playable
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.play(cell.index)
                            }
                        }
                    }

                    Repeater {
                        model: root.frame?.tiles ?? []

                        TileFace {
                            id: moving
                            required property var modelData
                            readonly property var movement: modelData
                            readonly property bool merging: root.frame?.kind === "merge" && movement.from !== movement.to
                            readonly property bool landing: root.frame?.kind === "fall" && root.frame.landing === movement.to
                            width: board.tileSize
                            height: width
                            value: movement.value
                            z: merging || landing ? 1 : 0
                            x: board.tileX(movement.from)
                            y: board.tileY(movement.from)

                            ParallelAnimation {
                                running: true
                                NumberAnimation {
                                    target: moving; property: "x"
                                    to: board.tileX(moving.movement.to)
                                    duration: moving.merging ? root.mergeMs : root.fallMs
                                    easing.type: Easing.OutCubic
                                }
                                NumberAnimation {
                                    target: moving; property: "y"
                                    to: board.tileY(moving.movement.to)
                                    duration: moving.merging ? root.mergeMs : root.fallMs
                                    easing.type: Easing.OutCubic
                                }
                                NumberAnimation {
                                    target: moving; property: "opacity"
                                    to: moving.merging ? 0.15 : 1
                                    duration: moving.merging ? root.mergeMs : 0
                                    easing.type: Easing.OutCubic
                                }
                                SequentialAnimation {
                                    PauseAnimation { duration: moving.landing ? root.fallMs : 0 }
                                    NumberAnimation {
                                        target: moving; property: "scale"
                                        to: moving.landing ? 1.12 : 1
                                        duration: moving.landing ? root.popUpMs : 0
                                        easing.type: Easing.OutCubic
                                    }
                                    NumberAnimation {
                                        target: moving; property: "scale"; to: 1
                                        duration: moving.landing ? root.popDownMs : 0
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }
                        }
                    }
                }

                Label {
                    Layout.fillWidth: true
                    visible: !!root.game?.result
                    text: root.game?.result === "won" ? strings.t("won") : strings.t("lost")
                    color: root.game?.result === "won" ? Commons.Color.accent : Commons.Color.urgent
                    font.bold: true
                }

                Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    color: Commons.Color.popups.text
                    text: strings.t("keys")
                }
            }
        }
    }
}
