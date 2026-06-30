import SwiftUI
import Combine
import AVFoundation

// MARK: - Game ViewModel

@MainActor
class GameViewModel: ObservableObject {
    @Published var board: [BoardPlayer?] = Array(repeating: nil, count: 9)
    @Published var current: BoardPlayer = .x
    @Published var result: GameResult = .playing {
        didSet {
            guard case .playing = result else {
                // Game over — kill the timer immediately no matter how we got here
                timerTask?.cancel()
                timerTask = nil
                return
            }
        }
    }
    @Published var isThinking = false
    @Published var timeLeft: Int = 10
    @Published var gameID = UUID()
    @Published var isPredictedDraw = false   // true when all lines are blocked before board is full

    var vsComputer: Bool = false
    var difficulty: GameDifficulty = .normal
    var computerSide: BoardPlayer = .o
    var boardSize: Int = 3
    var timerEnabled: Bool = false

    private var timerTask:    Task<Void, Never>? = nil
    private var computerTask: Task<Void, Never>? = nil   // kept so reset() can cancel MCTS

    // Win lines — built once when boardSize is set
    private var cachedLines: [[Int]] = []

    private func buildLines(n: Int) -> [[Int]] {
        var out: [[Int]] = []
        for r in 0..<n { out.append((0..<n).map { r*n + $0 }) }   // rows
        for c in 0..<n { out.append((0..<n).map { $0*n + c }) }   // cols
        out.append((0..<n).map { $0*n + $0 })                      // diag \
        out.append((0..<n).map { $0*n + (n-1-$0) })               // diag /
        return out
    }

    // MARK: - Tap
    func tap(_ i: Int) {
        guard case .playing = result,
              i >= 0, i < board.count,
              board[i] == nil,
              !isThinking else { return }
        timerTask?.cancel()
        timerTask = nil
        place(current, at: i)
        SoundManager.shared.play(.tap)
        guard case .playing = result else { return }   // game ended after place
        if vsComputer && current == computerSide {
            doComputerMove()
        } else if timerEnabled {
            startTimer()
        }
    }

    private func place(_ p: BoardPlayer, at i: Int) {
        withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
            board[i] = p
        }
        evaluateBoard()
        if case .playing = result {
            current = current.next
        }
    }

    // MARK: - Evaluate (win / draw / predicted-draw check)
    private func evaluateBoard() {
        let n = boardSize
        guard board.count == n * n else { return }

        // 1. Check for a winner
        for line in cachedLines {
            guard line.count == n else { continue }
            guard line.allSatisfy({ $0 >= 0 && $0 < board.count }) else { continue }
            guard let first = board[line[0]] else { continue }
            if line.allSatisfy({ board[$0] == first }) {
                timerTask?.cancel(); timerTask = nil
                withAnimation { result = .won(first, line) }
                SoundManager.shared.play(first == computerSide ? .lose : .win)
                return
            }
        }

        // 2. Board full → normal draw
        if !board.contains(nil) {
            timerTask?.cancel(); timerTask = nil
            withAnimation { result = .draw }
            SoundManager.shared.play(.draw)
            return
        }

        // 3. Dead-draw: every line contains at least one piece from each side
        //    → nobody can ever win; declare draw immediately
        if allLinesDead() {
            timerTask?.cancel(); timerTask = nil
            isPredictedDraw = true
            withAnimation { result = .draw }
            SoundManager.shared.play(.draw)
        }
    }

    /// Returns true when every possible winning line is permanently blocked
    /// (has at least one ✕ and at least one ○), so neither player can ever win.
    private func allLinesDead() -> Bool {
        for line in cachedLines {
            let hasX = line.contains { board[$0] == .x }
            let hasO = line.contains { board[$0] == .o }
            if !(hasX && hasO) { return false }   // this line is still winnable
        }
        return true
    }

    // MARK: - Reset
    /// `startNew = true`  → immediately start the next round (timer / AI).
    /// `startNew = false` → clean board & state only; used when navigating away.
    func reset(startNew: Bool = true) {
        timerTask?.cancel();    timerTask    = nil
        computerTask?.cancel(); computerTask = nil
        isThinking      = false
        isPredictedDraw = false
        gameID = UUID()
        cachedLines = buildLines(n: boardSize)
        withAnimation {
            board    = Array(repeating: nil, count: boardSize * boardSize)
            result   = .playing
            current  = .x
            timeLeft = 10
        }
        guard startNew else { return }
        if vsComputer && computerSide == .x {
            doComputerMove()
        } else if timerEnabled {
            startTimer()
        }
    }

    // MARK: - Timer
    func startTimer() {
        timerTask?.cancel()
        timerTask = nil
        timeLeft = 10

        timerTask = Task {
            var count = 10
            while count > 0 {
                do {
                    try await Task.sleep(nanoseconds: 1_000_000_000)
                } catch {
                    return // cancelled while sleeping
                }
                // Double-guard: cancellation flag AND result state
                guard !Task.isCancelled else { return }
                guard case .playing = self.result else { return }

                count -= 1
                self.timeLeft = count

                // Tick sounds only while still playing
                if count <= 3 && count > 0 {
                    guard case .playing = self.result else { return }
                    SoundManager.shared.play(.tap)
                }

                if count == 0 {
                    guard case .playing = self.result else { return }
                    self.timeExpired()
                    return
                }
            }
        }
    }

    private func timeExpired() {
        // Cancel current timer first
        timerTask?.cancel()
        timerTask = nil

        guard case .playing = result else { return }

        // Skip current player's turn
        current = current.next
        timeLeft = 10

        // If computer's turn after skip, let it move
        if vsComputer && current == computerSide {
            doComputerMove()
            // Timer will restart after computer moves (in tap())
        } else {
            // Human's turn — start fresh timer
            startTimer()
        }
    }

    // MARK: - Computer move dispatcher

    private func doComputerMove() {
        isThinking = true
        timerTask?.cancel(); timerTask = nil

        let snap  = board
        let lines = cachedLines
        let n     = boardSize
        let comp  = computerSide
        let diff  = difficulty
        let depth = maxDepth

        // Store the task so reset() can cancel it before it places a stale move
        computerTask = Task {
            try? await Task.sleep(nanoseconds: 150_000_000)

            // If the game was reset/navigated away while we slept, abort
            if Task.isCancelled { return }

            let idx = await Task.detached(priority: .userInitiated) {
                AI.bestMove(board: snap, n: n, comp: comp,
                            lines: lines, difficulty: diff, maxDepth: depth)
            }.value

            // If the game was reset while MCTS was running, abort — don't corrupt the new game
            if Task.isCancelled { return }

            self.isThinking = false
            guard case .playing = self.result else { return }
            self.place(self.computerSide, at: idx)
            SoundManager.shared.play(.tap)
            if self.timerEnabled, case .playing = self.result { self.startTimer() }
        }
    }

    // Deeper limits are affordable now that search is off-thread
    private var maxDepth: Int {
        switch boardSize {
        case 3:  return 9   // full search — 3×3 has only 9 cells
        case 4:  return 8   // ~50k nodes with good alpha-beta ordering
        default: return 5   // 5×5: manageable with ordering
        }
    }

    private func checkWinner(_ b: [BoardPlayer?]) -> BoardPlayer? {
        AI.checkWin(board: b, lines: cachedLines)
    }

    var winningLine: [Int] {
        if case .won(_, let l) = result { return l }
        return []
    }
}

// MARK: - AI Engine

private enum AI {

    // MARK: - Entry point

    static func bestMove(board: [BoardPlayer?], n: Int, comp: BoardPlayer,
                         lines: [[Int]], difficulty: GameDifficulty, maxDepth: Int) -> Int {
        switch difficulty {
        case .normal:
            return normalMove(board: board, n: n, comp: comp, lines: lines)
        case .unbeatable:
            if n == 3 {
                // 3×3: perfect minimax (full tree is tiny)
                return minimaxRoot(board: board, n: n, comp: comp,
                                   lines: lines, maxDepth: maxDepth)
            } else {
                // 4×4 / 5×5: MCTS — scales to any board, time-bounded
                return mctsMove(board: board, n: n, comp: comp, lines: lines)
            }
        }
    }

    // MARK: - Normal AI (all board sizes)

    static func normalMove(board: [BoardPlayer?], n: Int,
                           comp: BoardPlayer, lines: [[Int]]) -> Int {
        let opp = comp.next
        let emp = board.indices.filter { board[$0] == nil }
        if let w  = immediate(for: comp, board: board, n: n, lines: lines) { return w }
        if let b  = immediate(for: opp,  board: board, n: n, lines: lines) { return b }
        let centre = (n * n) / 2
        if board[centre] == nil { return centre }
        if let s  = setup(for: comp, board: board, n: n, lines: lines) { return s }
        if let bs = setup(for: opp,  board: board, n: n, lines: lines) { return bs }
        let corners = [0, n - 1, n * (n - 1), n * n - 1].filter { board[$0] == nil }
        if let c = corners.randomElement() { return c }
        return emp.randomElement() ?? 0
    }

    // n-1 in a row with exactly 1 empty → instant win or block
    static func immediate(for p: BoardPlayer, board: [BoardPlayer?],
                          n: Int, lines: [[Int]]) -> Int? {
        for line in lines {
            let mine  = line.filter { board[$0] == p   }.count
            let empty = line.filter { board[$0] == nil }
            guard mine == n - 1, empty.count == 1 else { continue }
            return empty[0]
        }
        return nil
    }

    // n-2 in a row, uncontested (setup move, useful on 4×4 / 5×5)
    private static func setup(for p: BoardPlayer, board: [BoardPlayer?],
                               n: Int, lines: [[Int]]) -> Int? {
        let target = n - 2
        guard target >= 2 else { return nil }
        for line in lines {
            let mine = line.filter { board[$0] == p }.count
            let opp  = line.filter { board[$0] != nil && board[$0] != p }.count
            guard opp == 0, mine == target,
                  let cell = line.first(where: { board[$0] == nil }) else { continue }
            return cell
        }
        return nil
    }

    // MARK: - MCTS (Monte Carlo Tree Search) for 4×4 and 5×5

    // A single MCTS node — holds the board state reached by one move.
    private final class MCTSNode {
        let board:  [BoardPlayer?]
        let move:   Int
        let mover:  BoardPlayer
        let lines:  [[Int]]
        let n:      Int

        weak var parent: MCTSNode?
        var children:     [MCTSNode] = []
        // Stored as plain array — NO shuffled() call on init (expensive)
        var untriedMoves: [Int]

        var wins:   Double = 0
        var visits: Int    = 0

        let isTerminal: Bool

        init(board: [BoardPlayer?], move: Int, mover: BoardPlayer,
             n: Int, lines: [[Int]], parent: MCTSNode? = nil) {
            self.board  = board
            self.move   = move
            self.mover  = mover
            self.n      = n
            self.lines  = lines
            self.parent = parent
            let hasWinner     = AI.checkWin(board: board, lines: lines) != nil
            self.isTerminal   = hasWinner || !board.contains(nil)
            // Simple filter — no sort/shuffle overhead here
            self.untriedMoves = board.indices.filter { board[$0] == nil }
        }

        var isFullyExpanded: Bool { untriedMoves.isEmpty }

        func ucb1(c: Double) -> Double {
            guard visits > 0, let p = parent, p.visits > 0 else { return .infinity }
            return (wins / Double(visits)) + c * sqrt(log(Double(p.visits)) / Double(visits))
        }

        func selectChild(c: Double) -> MCTSNode {
            children.max(by: { $0.ucb1(c: c) < $1.ucb1(c: c) })!
        }

        func expand() -> MCTSNode {
            // Pick a RANDOM untried move (swap-remove is O(1), no shuffle needed)
            let idx = Int.random(in: 0 ..< untriedMoves.count)
            untriedMoves.swapAt(idx, untriedMoves.count - 1)
            let m = untriedMoves.removeLast()

            var nb = board
            nb[m] = mover.next
            let child = MCTSNode(board: nb, move: m, mover: mover.next,
                                 n: n, lines: lines, parent: self)
            children.append(child)
            return child
        }

        // Pure random rollout — fast, no extra allocations
        func rollout() -> Double {
            var b       = board
            var current = mover.next

            // Reuse a small stack buffer for empty-cell indices
            var emptyBuf = [Int](repeating: 0, count: b.count)

            while true {
                // Check win
                if let w = AI.checkWin(board: b, lines: lines) {
                    return w == mover ? 1.0 : 0.0
                }
                // Collect empty cells into buffer (no heap alloc)
                var emptyCount = 0
                for i in b.indices where b[i] == nil {
                    emptyBuf[emptyCount] = i
                    emptyCount += 1
                }
                if emptyCount == 0 { return 0.5 }
                // Pick random empty cell
                let pick = emptyBuf[Int.random(in: 0 ..< emptyCount)]
                b[pick] = current
                current = current.next
            }
        }

        func backpropagate(result: Double) {
            visits += 1
            wins   += result
            parent?.backpropagate(result: 1.0 - result)
        }
    }

    // Time-bounded MCTS — runs as many iterations as the device can in the budget.
    static func mctsMove(board: [BoardPlayer?], n: Int,
                         comp: BoardPlayer, lines: [[Int]]) -> Int {
        let opp = comp.next
        if let w = immediate(for: comp, board: board, n: n, lines: lines) { return w }
        if let b = immediate(for: opp,  board: board, n: n, lines: lines) { return b }

        let root     = MCTSNode(board: board, move: -1, mover: opp, n: n, lines: lines)
        // Budget: 0.6 s — fast device gets more iterations, slow device still stays responsive
        let deadline = Date().addingTimeInterval(0.6)
        var iters    = 0

        repeat {
            var node = root
            // 1. Selection
            while !node.isTerminal && node.isFullyExpanded {
                node = node.selectChild(c: 1.414)
            }
            // 2. Expansion
            if !node.isTerminal { node = node.expand() }
            // 3. Rollout
            let result = node.rollout()
            // 4. Backpropagation
            node.backpropagate(result: result)
            iters += 1
            // Check the clock every 200 iterations to keep overhead tiny
        } while iters % 200 != 0 || Date() < deadline

        return root.children.max(by: { $0.visits < $1.visits })?.move
            ?? board.indices.first(where: { board[$0] == nil }) ?? 0
    }

    // MARK: - Minimax (3×3 only — perfect play)

    static func minimaxRoot(board: [BoardPlayer?], n: Int, comp: BoardPlayer,
                             lines: [[Int]], maxDepth: Int) -> Int {
        var best = -1, bestScore = Int.min
        var board = board
        for i in centreFirst(board: board, n: n) {
            board[i] = comp
            let score = minimax(board: board, depth: 1, isMax: false,
                                n: n, comp: comp, lines: lines, maxDepth: maxDepth,
                                alpha: Int.min, beta: Int.max)
            board[i] = nil
            if score > bestScore { bestScore = score; best = i }
        }
        if best == -1 { best = board.indices.first(where: { board[$0] == nil }) ?? 0 }
        return best
    }

    private static func minimax(board: [BoardPlayer?], depth: Int, isMax: Bool,
                                n: Int, comp: BoardPlayer, lines: [[Int]],
                                maxDepth: Int, alpha: Int, beta: Int) -> Int {
        if let w = checkWin(board: board, lines: lines) {
            return w == comp ? (10000 - depth) : (depth - 10000)
        }
        if !board.contains(nil) { return 0 }
        if depth >= maxDepth    { return 0 } // 3×3 never hits this with maxDepth=9

        var board = board, alpha = alpha, beta = beta
        let moves = centreFirst(board: board, n: n)

        if isMax {
            var best = Int.min
            for i in moves {
                board[i] = comp
                best = max(best, minimax(board: board, depth: depth + 1, isMax: false,
                                         n: n, comp: comp, lines: lines, maxDepth: maxDepth,
                                         alpha: alpha, beta: beta))
                board[i] = nil
                alpha = max(alpha, best)
                if beta <= alpha { break }
            }
            return best
        } else {
            var best = Int.max
            for i in moves {
                board[i] = comp.next
                best = min(best, minimax(board: board, depth: depth + 1, isMax: true,
                                         n: n, comp: comp, lines: lines, maxDepth: maxDepth,
                                         alpha: alpha, beta: beta))
                board[i] = nil
                beta = min(beta, best)
                if beta <= alpha { break }
            }
            return best
        }
    }

    // MARK: - Shared helpers

    // Check if any player has won; returns the winner or nil
    static func checkWin(board: [BoardPlayer?], lines: [[Int]]) -> BoardPlayer? {
        for line in lines {
            guard !line.isEmpty, let first = board[line[0]] else { continue }
            if line.allSatisfy({ board[$0] == first }) { return first }
        }
        return nil
    }

    // Empty cells sorted centre-outward for better alpha-beta pruning
    private static func centreFirst(board: [BoardPlayer?], n: Int) -> [Int] {
        let half = n / 2
        return board.indices.filter { board[$0] == nil }.sorted {
            abs($0 / n - half) + abs($0 % n - half) <
            abs($1 / n - half) + abs($1 % n - half)
        }
    }
}

