import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import qs.Ui as Ui
import "Game.js" as Game

Ui.Panel {
    id: root
    moduleName: "io.github.fdsa15963.ten-game"
    implicitWidth: icon.implicitWidth
    implicitHeight: icon.implicitHeight

    readonly property var modes: ["classic", "endless", "breakthrough"]
    readonly property var animationOptions: ["system", "fast", "off"]
    property string mode: "classic"
    property string animationSetting: "system"
    property string openAs: "dropdown"
    readonly property bool useWindow: openAs === "window"
    readonly property int contentPadding: Commons.Style.space(14)
    readonly property int gameWidth: Commons.Style.space(320)
    property var savedGames: ({})
    property var bestScores: ({})
    property bool ready: false
    property bool settingsOpen: false
    property var game: null
    property int selected: 0

    property var nextGame: null
    property var frames: []
    property var frame: null
    property int frameIndex: 0
    readonly property bool playing: nextGame !== null
    readonly property int mergeMs: root.duration(235)
    readonly property int fallMs: root.duration(265)
    readonly property int popUpMs: root.duration(65)
    readonly property int popDownMs: root.duration(100)

    function duration(ms) {
        return animationSetting === "off" ? 0 :
            Commons.Style.duration(animationSetting === "fast" ? Math.round(ms * 0.55) : ms)
    }

    function restore(raw) {
        if (ready)
            return
        let data = {}
        try {
            data = raw ? JSON.parse(raw) || {} : {}
        } catch (error) {
            console.warn("Ten Game: could not read saved state", error)
        }
        const games = {}
        const bests = {}
        for (const key of modes) {
            if (Game.validState(data.games?.[key], key))
                games[key] = data.games[key]
            const best = data.bestScores?.[key]
            if (Number.isFinite(best) && best >= 0)
                bests[key] = best
        }
        savedGames = games
        bestScores = bests
        mode = modes.includes(data.mode) ? data.mode : "classic"
        animationSetting = animationOptions.includes(data.animationSetting) ? data.animationSetting : "system"
        openAs = data.openAs === "window" ? "window" : "dropdown"
        ready = true
        if (opened)
            resumeGame()
    }

    function save() {
        stateFile.setText(JSON.stringify({
            mode: mode, animationSetting: animationSetting, openAs: openAs,
            games: savedGames, bestScores: bestScores
        }) + "\n")
    }

    function commit(result) {
        game = result
        savedGames = Object.assign({}, savedGames, { [mode]: result })
        if (result.result && result.score > (bestScores[mode] ?? 0))
            bestScores = Object.assign({}, bestScores, { [mode]: result.score })
        save()
    }

    function resumeGame() {
        selected = 0
        if (savedGames[mode])
            game = savedGames[mode]
        else
            commit(Game.start(Math.random, mode))
    }

    function selectMode(value) {
        if (mode === value)
            return
        mode = value
        if (savedGames[mode])
            save()
        resumeGame()
    }

    function toggleSettings() {
        settingsOpen = !settingsOpen
        controls.contentY = 0
        controls.forceActiveFocus()
    }

    FileView {
        id: stateFile
        path: Quickshell.env("HOME") + "/.local/state/omarchy/ten-game.json"
        atomicWrites: true
        blockWrites: true
        printErrors: false
        onSaveFailed: (error) => console.warn("Ten Game: could not save state", error)
        onLoaded: root.restore(text())
        onLoadFailed: root.restore("")
    }

    onOpenedChanged: {
        if (opened) {
            tilePalette.reload()
            ready = false
            game = null
            stateFile.reload()
        } else {
            if (playing)
                finishMove()
            settingsOpen = false
        }
    }

    function settle(result) {
        const previousLevel = game.level
        commit(result)
        if (result.mode === "breakthrough" && result.level >= 10 && duration(600) > 0 &&
                Math.floor(result.level / 5) > Math.floor(previousLevel / 5)) {
            const cell = result.board.indexOf(result.level)
            if (cell >= 0)
                tierEffect.createObject(board, { cell: cell, value: result.level })
        }
    }

    function play(index) {
        if (!game || playing || settingsOpen)
            return
        selected = index
        const moveFrames = []
        const result = Game.play(game, index, Math.random, moveFrames)
        if (result === game)
            return
        if (!moveFrames.length || duration(100) === 0) {
            settle(result)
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
        const result = nextGame
        nextGame = null
        frame = null
        frames = []
        settle(result)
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
        property double value: 0
        property bool highlighted: false
        radius: Commons.Style.cornerRadius
        color: tilePalette.swatch(value, root.game?.mode === "breakthrough")
        border.width: highlighted ? 2 : 0
        border.color: tilePalette.ink(color)

        Label {
            anchors.centerIn: parent
            width: face.width - Commons.Style.space(6)
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.Fit
            minimumPixelSize: 9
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
        owner: root
        bar: root.bar
        anchorItem: icon
        open: root.opened && root.ready && !root.useWindow
        padding: root.contentPadding
        focusTarget: controls
        contentWidth: fittedContentWidth(root.gameWidth + verticalContentInset)
        contentHeight: fittedContentHeight(content.implicitHeight)

        Item {
            id: dropdownContent
            anchors.fill: parent
        }
    }

    FloatingWindow {
        visible: root.opened && root.ready && root.useWindow
        title: "Ten Game"
        color: Commons.Color.popups.background
        implicitWidth: root.gameWidth + root.contentPadding * 2
        implicitHeight: Math.ceil(content.implicitHeight) + root.contentPadding * 2
        minimumSize: Qt.size(implicitWidth, implicitHeight)
        maximumSize: minimumSize

        onVisibleChanged: {
            if (visible)
                Qt.callLater(function() { controls.forceActiveFocus() })
            else if (root.opened && root.ready && root.useWindow)
                root.close()
        }

        Item {
            id: windowContent
            anchors.fill: parent
            anchors.margins: root.contentPadding
        }
    }

    Flickable {
        id: controls
        parent: root.useWindow ? windowContent : dropdownContent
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
            if (root.settingsOpen) {
                if (event.key === Qt.Key_Escape) {
                    root.toggleSettings()
                    event.accepted = true
                }
                return
            }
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

                Label {
                    Layout.fillWidth: true
                    text: strings.t(root.settingsOpen ? "settings" : root.mode)
                    font.bold: true
                }
                Ui.Button {
                    visible: !root.settingsOpen
                    text: strings.t("new")
                    bordered: true
                    enabled: root.ready && !root.playing
                    onClicked: {
                        root.commit(Game.start(Math.random, root.mode))
                        root.selected = 0
                        controls.contentY = 0
                        controls.forceActiveFocus()
                    }
                }
                Ui.Button {
                    id: settingsButton
                    text: root.settingsOpen ? strings.t("back") : ""
                    tooltipText: strings.t(root.settingsOpen ? "back" : "settings")
                    Accessible.name: tooltipText
                    focusable: root.settingsOpen
                    bordered: root.settingsOpen
                    Layout.minimumWidth: root.settingsOpen ? implicitWidth : Commons.Style.space(36)
                    Layout.minimumHeight: Commons.Style.space(32)
                    enabled: root.ready && !root.playing
                    onClicked: root.toggleSettings()

                    Shape {
                        anchors.centerIn: parent
                        visible: !root.settingsOpen
                        width: 24
                        height: 24
                        scale: Commons.Style.space(20) / width
                        opacity: settingsButton.enabled ? 1 : 0.4

                        ShapePath {
                            strokeWidth: -1
                            fillColor: settingsButton.foreground
                            fillRule: ShapePath.OddEvenFill
                            PathSvg {
                                path: "M 19.43 12.98 C 19.47 12.66 19.5 12.34 19.5 12 C 19.5 11.66 19.47 11.34 19.43 11.02 L 21.54 9.37 L 19.54 5.91 L 17.05 6.91 C 16.53 6.51 15.97 6.18 15.36 5.93 L 14.98 3.28 H 10.98 L 10.6 5.93 C 9.99 6.18 9.43 6.52 8.91 6.91 L 6.42 5.91 L 4.42 9.37 L 6.53 11.02 C 6.49 11.34 6.46 11.67 6.46 12 C 6.46 12.33 6.49 12.66 6.53 12.98 L 4.42 14.63 L 6.42 18.09 L 8.91 17.09 C 9.43 17.49 9.99 17.82 10.6 18.07 L 10.98 20.72 H 14.98 L 15.36 18.07 C 15.97 17.82 16.53 17.48 17.05 17.09 L 19.54 18.09 L 21.54 14.63 Z M 12.98 14.9 A 2.9 2.9 0 1 0 12.98 9.1 A 2.9 2.9 0 1 0 12.98 14.9 Z"
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: root.settingsOpen
                spacing: Commons.Style.space(8)

                Label { text: strings.t("openAs") }
                RowLayout {
                    Repeater {
                        model: ["dropdown", "window"]
                        Ui.Button {
                            required property string modelData
                            text: strings.t(modelData)
                            focusable: true
                            selected: root.openAs === modelData
                            bordered: true
                            onClicked: {
                                if (root.openAs === modelData)
                                    return
                                root.openAs = modelData
                                root.save()
                            }
                        }
                    }
                }
                Label { text: strings.t("mode") }
                RowLayout {
                    Repeater {
                        model: root.modes
                        Ui.Button {
                            required property string modelData
                            text: strings.t(modelData)
                            focusable: true
                            selected: root.mode === modelData
                            bordered: true
                            onClicked: root.selectMode(modelData)
                        }
                    }
                }
                Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: strings.t(root.mode + "Description")
                }
                Label { text: strings.t("animation") }
                RowLayout {
                    Repeater {
                        model: root.animationOptions
                        Ui.Button {
                            required property string modelData
                            text: strings.t(modelData)
                            focusable: true
                            selected: root.animationSetting === modelData
                            bordered: true
                            onClicked: {
                                root.animationSetting = modelData
                                root.save()
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: !root.settingsOpen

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
                Label {
                    text: strings.t("best").arg(Commons.I18n.formatNumber(root.bestScores[root.mode] ?? 0))
                }
            }

            Item {
                id: board
                visible: !root.settingsOpen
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
                    id: tierEffect

                    Rectangle {
                        id: flash
                        required property int cell
                        required property double value
                        x: board.tileX(cell)
                        y: board.tileY(cell)
                        width: board.tileSize
                        height: width
                        z: 3
                        radius: Commons.Style.cornerRadius
                        color: Qt.alpha(Qt.lighter(tilePalette.swatch(value, true), 1.65), 0.22)
                        border.width: Commons.Style.space(3)
                        border.color: Qt.lighter(tilePalette.swatch(value, true), 1.85)

                        ParallelAnimation {
                            running: true
                            onFinished: flash.destroy()
                            NumberAnimation {
                                target: flash; property: "opacity"; from: 1; to: 0
                                duration: root.duration(600)
                                easing.type: Easing.InCubic
                            }
                            NumberAnimation {
                                target: flash; property: "scale"; from: 0.88; to: 1.08
                                duration: root.duration(600)
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }

                Component {
                    id: scoreEffect

                    Label {
                        id: pointsLabel
                        required property int cell
                        required property double points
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
                                    duration: root.duration(75)
                                }
                                NumberAnimation {
                                    target: pointsLabel; property: "y"; to: pointsLabel.landingY
                                    duration: root.duration(75)
                                    easing.type: Easing.OutCubic
                                }
                            }
                            PauseAnimation { duration: root.duration(95) }
                            ParallelAnimation {
                                NumberAnimation {
                                    target: pointsLabel; property: "opacity"; to: 0
                                    duration: root.duration(240)
                                }
                                NumberAnimation {
                                    target: pointsLabel; property: "y"; to: pointsLabel.endY
                                    duration: root.duration(240)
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
                        readonly property double value: root.game?.board[index] ?? 0
                        readonly property bool playable: root.game && !root.playing && !root.game.result && Game.canRaise(root.game.mode, value)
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
                        readonly property bool merging: root.frame?.kind === "merge" && modelData.from !== modelData.to
                        readonly property bool landing: root.frame?.kind === "fall" && root.frame.landing === modelData.to
                        width: board.tileSize
                        height: width
                        value: modelData.value
                        z: merging || landing ? 1 : 0
                        x: board.tileX(modelData.from)
                        y: board.tileY(modelData.from)

                        ParallelAnimation {
                            running: true
                            NumberAnimation {
                                target: moving; property: "x"
                                to: board.tileX(moving.modelData.to)
                                duration: moving.merging ? root.mergeMs : root.fallMs
                                easing.type: Easing.OutCubic
                            }
                            NumberAnimation {
                                target: moving; property: "y"
                                to: board.tileY(moving.modelData.to)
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
                visible: !root.settingsOpen && !!root.game?.result
                text: strings.t(root.game?.result || "lost")
                color: root.game?.result === "lost" ? Commons.Color.urgent : Commons.Color.accent
                font.bold: true
            }

            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: Commons.Color.popups.text
                visible: !root.settingsOpen
                text: strings.t("keys")
            }
        }
    }
}
