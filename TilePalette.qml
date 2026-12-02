import QtQuick
import Quickshell.Io
import qs.Commons as Commons

Item {
    id: root
    property var colors: ({})
    readonly property var hues: [
        Commons.Color.foreground,
        Commons.Color.foreground,
        Commons.Color.foreground,
        colors.cyan || colors.color6 || "#70b8a5",
        colors.green || colors.color2 || "#8cb969",
        colors.orange || "#cf916e",
        colors.red || colors.color1 || Commons.Color.urgent,
        colors.magenta || colors.color5 || "#c98db4",
        colors.blue || colors.color4 || Commons.Color.accent,
        colors.bright_yellow || colors.color11 || "#ffe1a0"
    ]
    readonly property var strengths: [0.08, 0.16, 0.24, 0.66, 0.73, 0.80, 0.87, 0.94, 1.0, 1.0]

    readonly property var fills: {
        const result = hues.map((hue, index) =>
            blend(index === 9 ? Qt.lighter(hue, 1.20) : hue, strengths[index]))
        const alternatives = [colors.yellow || colors.color3, ...hues.slice(3, 9),
                              "#e5bc55", "#55b8dc", "#d876b1", "#72bd83", "#ed7765",
                              "#817ce0", "#40b9a6", "#e99a55", "#bf5d7f", "#a3b35a",
                              "#5699e7", "#d78de1", "#a87558", "#69b651"]
        for (let step = 0; step < 24; step++)
            alternatives.push(Qt.hsla(step / 24, 0.65, 0.60, 1))
        return assignBrightColors(result, alternatives.filter(hue => !!hue))
    }

    function assignBrightColors(fills, alternatives) {
        const candidates = fills.map((fill, index) =>
            [fill, ...alternatives.map(hue => blend(hue, strengths[index]))])
        const chosen = [fills[9]]
        let budget = 4000

        function assign(index) {
            if (index === 9) return true
            if (--budget < 0) return false
            for (const candidate of candidates[index]) {
                if (chosen.some(other => separationFrom(candidate, other) < 0)) continue
                chosen.push(candidate)
                if (assign(index + 1)) return true
                chosen.pop()
                if (budget < 0) return false
            }
            return false
        }

        if (!assign(3)) {
            for (let index = 3; index < 9; index++)
                chosen.push(bestSeparated(candidates[index], chosen))
        }
        return [...fills.slice(0, 3), ...chosen.slice(1), chosen[0]]
    }

    readonly property var tierHues: [0.54, 0.78, 0.12, 0.96, 0.43, 0.04]

    function swatch(value, breakthrough) {
        if (value < 1) return "transparent"
        if (!breakthrough || value < 10) return fills[value - 1]
        const tier = Math.floor((value - 10) / 5)
        return Qt.hsla(tierHues[tier % tierHues.length], 0.76, 0.42 + (value % 5) * 0.065, 1)
    }

    function blend(hue, strength) {
        return Qt.tint(Qt.alpha(Commons.Color.popups.background, 1),
                       Commons.Util.alpha(hue, strength))
    }

    function bestSeparated(candidates, chosen) {
        let best = candidates[0]
        let bestMargin = -Infinity
        for (const candidate of candidates) {
            const margin = Math.min(...chosen.map(other => separationFrom(candidate, other)))
            if (margin >= 0) return candidate
            if (margin > bestMargin) {
                best = candidate
                bestMargin = margin
            }
        }
        return best
    }

    function separationFrom(fill, other) {
        const colorMargin = Math.hypot(fill.r - other.r, fill.g - other.g, fill.b - other.b) - 0.23
        if (fill.hslSaturation < 0.12 || other.hslSaturation < 0.12)
            return colorMargin
        const gap = Math.abs(fill.hslHue - other.hslHue)
        return Math.min(colorMargin, Math.min(gap, 1 - gap) - 42 / 360)
    }

    function reload() { themeFile.reload() }

    function ink(fill) {
        const luminance = 0.2126 * linear(fill.r) + 0.7152 * linear(fill.g) + 0.0722 * linear(fill.b)
        return luminance > 0.179 ? "#000000" : "#ffffff"
    }

    function linear(channel) {
        return channel <= 0.04045 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4)
    }

    FileView {
        id: themeFile
        path: Commons.Color.currentThemePath + "/colors.toml"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const parsed = {}
            const lines = text().split("\n")
            for (const line of lines) {
                const entry = line.match(/^\s*([a-z0-9_]+)\s*=\s*["'](#[0-9a-f]{6})["']/i)
                if (entry) parsed[entry[1]] = entry[2]
            }
            root.colors = parsed
        }
    }
}
