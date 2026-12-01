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
        const alternatives = [colors.yellow || colors.color3, hues[3], hues[7], hues[8],
                              "#e5bc55", "#55b8dc", "#d876b1", "#72bd83", "#ed7765"]
        result[5] = distinguish(result[5], strengths[5], [result[4]], alternatives)
        result[6] = distinguish(result[6], strengths[6], [result[4], result[5]], alternatives)
        return result
    }

    function swatch(value) {
        return value < 1 ? "transparent" : fills[value - 1]
    }

    function blend(hue, strength) {
        return Qt.tint(Qt.alpha(Commons.Color.popups.background, 1),
                       Commons.Util.alpha(hue, strength))
    }

    function distinguish(fill, strength, neighbors, alternatives) {
        const threshold = 0.23
        let best = fill
        let bestDistance = Math.min(...neighbors.map(other => distance(fill, other)))
        if (bestDistance >= threshold) return best

        for (const hue of alternatives) {
            if (!hue) continue
            const candidate = blend(hue, strength)
            const separation = Math.min(...neighbors.map(other => distance(candidate, other)))
            if (separation >= threshold) return candidate
            if (separation > bestDistance) {
                best = candidate
                bestDistance = separation
            }
        }
        return best
    }

    function distance(a, b) {
        return Math.hypot(a.r - b.r, a.g - b.g, a.b - b.b)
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
