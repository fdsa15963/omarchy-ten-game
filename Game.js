const size = 5
const maxLife = 5

function connected(board, start) {
    const tiles = [start]
    const value = board[start]
    for (let i = 0; i < tiles.length; i++) {
        const cell = tiles[i]
        const column = cell % size
        const neighbors = [cell - size, cell + size]
        if (column > 0) neighbors.push(cell - 1)
        if (column < size - 1) neighbors.push(cell + 1)
        for (const next of neighbors) {
            if (board[next] === value && !tiles.includes(next))
                tiles.push(next)
        }
    }
    return tiles
}

function randomTile(level, random) {
    return Math.floor(random() * (level >= 7 ? 6 : 5)) + 1
}

function start(random = Math.random, mode = "classic") {
    const board = []
    for (let i = 0; i < size * size; i++) {
        board.push(randomTile(5, random))
        while (connected(board, i).length >= 3)
            board[i] = board[i] % 5 + 1
    }
    return { board: board, life: maxLife, score: 0, steps: 0, level: 5, result: "", mode: mode }
}

function refill(board, level, random) {
    const movements = []
    for (let column = 0; column < size; column++) {
        let bottom = (size - 1) * size + column
        for (let cell = bottom; cell >= 0; cell -= size) {
            if (board[cell] !== 0) {
                movements.push({ from: cell, to: bottom, value: board[cell] })
                board[bottom] = board[cell]
                bottom -= size
            }
        }
        const newRows = Math.floor(bottom / size) + 1
        for (; bottom >= 0; bottom -= size) {
            board[bottom] = randomTile(level, random)
            movements.push({ from: bottom - newRows * size, to: bottom, value: board[bottom] })
        }
    }
    return movements
}

function canRaise(mode, value) {
    return mode === "breakthrough" || value < (mode === "endless" ? 10 : 9)
}

function validState(state, mode) {
    return state && state.mode === mode && Array.isArray(state.board) &&
        state.board.length === size * size &&
        state.board.every(value => Number.isSafeInteger(value) && value > 0) &&
        Number.isInteger(state.life) && state.life >= 0 && state.life <= maxLife &&
        Number.isFinite(state.score) && state.score >= 0 &&
        Number.isSafeInteger(state.steps) && state.steps >= 0 &&
        Number.isSafeInteger(state.level) && state.level >= 5 &&
        ["", "won", "lost", "full"].includes(state.result)
}

function play(state, cell, random = Math.random, frames = []) {
    if (state.result || !Number.isInteger(cell) || cell < 0 ||
            cell >= state.board.length || !canRaise(state.mode, state.board[cell]))
        return state

    const mode = state.mode || "classic"
    const board = state.board.slice()
    let life = state.life - 1
    let score = state.score
    let level = state.level
    let result = ""
    board[cell]++

    let group = connected(board, cell)
    const merged = group.length >= 3
    for (let count = 0; group.length >= 3 && count < 52 && (mode !== "endless" || board[group[0]] < 10); count++) {
        const target = group[0]
        const value = board[target]
        const points = group.length * value
        frames.push({
            kind: "merge",
            life: life,
            score: score,
            tiles: board.map((tile, index) => ({
                from: index, to: group.includes(index) ? target : index, value: tile
            }))
        })
        for (const tile of group)
            board[tile] = 0
        board[target] = value + 1
        const tiles = refill(board, level, random)
        score += points
        life = Math.min(maxLife, life + 1)
        frames.push({
            kind: "fall",
            tiles: tiles,
            landing: tiles.find(tile => tile.from === target).to,
            target: target,
            life: life,
            score: score,
            points: points
        })
        if (mode === "classic" && value === 9) {
            result = "won"
            score += board.reduce((sum, tile) => sum + tile, 0)
            break
        }
        group = []
        for (let next = 0; next < board.length; next++) {
            const candidate = connected(board, next)
            if (candidate.length >= 3 && (mode !== "endless" || board[next] < 10)) {
                group = candidate
                break
            }
        }
    }

    if (merged || mode === "breakthrough") level = Math.max(level, ...board)
    if (mode === "endless" && board.every(value => value === 10))
        result = "full"
    else if (!result && life === 0)
        result = "lost"

    if (mode === "endless" && result)
        score += board.reduce((sum, tile) => sum + tile, 0)

    if (mode === "classic" && result === "lost")
        score = 0

    return { board: board, life: life, score: score, steps: state.steps + 1,
             level: level, result: result, mode: mode }
}
