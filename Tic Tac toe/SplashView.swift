import SwiftUI
import AudioToolbox

// MARK: - Splash View

struct SplashView: View {
    let onComplete: () -> Void

    // Title
    @State private var titleOpacity: Double = 0
    @State private var titleY: CGFloat    = 60

    // Grid line draw progress (0 → 1)
    @State private var vLine1: CGFloat = 0
    @State private var vLine2: CGFloat = 0
    @State private var hLine1: CGFloat = 0
    @State private var hLine2: CGFloat = 0

    // Board pieces
    @State private var boardPieces: [BoardPlayer?] = Array(repeating: nil, count: 9)

    // Win line draw progress + pulse
    @State private var winTrim:  CGFloat = 0
    @State private var winPulse: Bool    = false

    // "choose your battle" subtitle
    @State private var subtitleOpacity: Double = 0

    // Whole-view fade for exit
    @State private var viewOpacity: Double = 1

    let boardSize: CGFloat = 270

    // X wins the main diagonal 0–4–8
    private let sequence: [(Int, BoardPlayer)] = [
        (0, .x), (3, .o), (4, .x), (5, .o), (8, .x)
    ]
    private let winCells = [0, 4, 8]

    // MARK: - Body

    var body: some View {
        ZStack {
            Color(hex: "EFEFEB").ignoresSafeArea()

            VStack(spacing: 40) {
                titleSection
                boardSection
                subtitleSection
            }
        }
        .opacity(viewOpacity)
        .onAppear { runAnimation() }
    }

    // MARK: - Title

    private var titleSection: some View {
        ZStack {
            ForEach(1..<9, id: \.self) { i in
                Text("TIC TAC TOE")
                    .font(.system(size: 36, weight: .black))
                    .tracking(5)
                    .foregroundColor(Color(hex: "1a1a1a").opacity(0.045))
                    .offset(x: CGFloat(-i) * 1.1, y: CGFloat(i) * 1.1)
            }
            Text("TIC TAC TOE")
                .font(.system(size: 36, weight: .black))
                .tracking(5)
                .foregroundColor(Color(hex: "1a1a1a"))
        }
        .opacity(titleOpacity)
        .offset(y: titleY)
        .animation(.spring(response: 0.7, dampingFraction: 0.68), value: titleOpacity)
        .animation(.spring(response: 0.7, dampingFraction: 0.68), value: titleY)
    }

    // MARK: - Board

    private var boardSection: some View {
        ZStack {
            gridLines
            pieces
            winLineView
        }
        .frame(width: boardSize, height: boardSize)
    }

    @ViewBuilder
    private var gridLines: some View {
        let t = boardSize / 3
        ZStack {
            trimLine(x1: t,   y1: 0,         x2: t,   y2: boardSize, trim: vLine1)
            trimLine(x1: t*2, y1: 0,         x2: t*2, y2: boardSize, trim: vLine2)
            trimLine(x1: 0,   y1: t,         x2: boardSize, y2: t,   trim: hLine1)
            trimLine(x1: 0,   y1: t*2,       x2: boardSize, y2: t*2, trim: hLine2)
        }
    }

    private func trimLine(x1: CGFloat, y1: CGFloat,
                          x2: CGFloat, y2: CGFloat, trim: CGFloat) -> some View {
        Path { p in
            p.move(to: CGPoint(x: x1, y: y1))
            p.addLine(to: CGPoint(x: x2, y: y2))
        }
        .trim(from: 0, to: trim)
        .stroke(
            Color(hex: "1a1a1a").opacity(0.16),
            style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
        )
        .animation(.easeInOut(duration: 0.32), value: trim)
    }

    @ViewBuilder
    private var pieces: some View {
        let third = boardSize / 3
        VStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { col in
                        let idx = row * 3 + col
                        ZStack {
                            if let piece = boardPieces[idx] {
                                let isWin = winCells.contains(idx)
                                pieceSymbol(piece: piece, size: third, isWin: isWin)
                                    .transition(
                                        .scale(scale: 0.05)
                                        .combined(with: .opacity)
                                    )
                            }
                        }
                        .frame(width: third, height: third)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func pieceSymbol(piece: BoardPlayer, size: CGFloat, isWin: Bool) -> some View {
        let accent: Color = piece == .x ? Color(hex: "1a1a1a") : Color(hex: "C0392B")
        let sym = piece == .x ? "✕" : "○"
        ZStack {
            ForEach(1..<6, id: \.self) { i in
                Text(sym)
                    .font(.system(size: size * 0.50, weight: .black))
                    .foregroundColor(accent.opacity(0.07))
                    .offset(x: CGFloat(-i) * 1.0, y: CGFloat(i) * 1.0)
            }
            Text(sym)
                .font(.system(size: size * 0.50, weight: .black))
                .foregroundColor(accent)
        }
        .scaleEffect(winPulse && isWin ? 1.18 : 1.0)
        .animation(.spring(response: 0.38, dampingFraction: 0.48), value: winPulse)
    }

    @ViewBuilder
    private var winLineView: some View {
        let t   = boardSize / 3
        let pad = CGFloat(18)
        Path { p in
            p.move(to:    CGPoint(x: t * 0.5 - pad, y: t * 0.5 - pad))
            p.addLine(to: CGPoint(x: t * 2.5 + pad, y: t * 2.5 + pad))
        }
        .trim(from: 0, to: winTrim)
        .stroke(
            Color(hex: "1a1a1a"),
            style: StrokeStyle(lineWidth: 5, lineCap: .round)
        )
        .shadow(color: Color(hex: "1a1a1a").opacity(0.18), radius: 8)
        .animation(.easeOut(duration: 0.42), value: winTrim)
    }

    // MARK: - Subtitle

    private var subtitleSection: some View {
        Text("choose your battle")
            .font(.system(size: 12, weight: .medium))
            .tracking(3)
            .foregroundColor(Color(hex: "1a1a1a").opacity(0.38))
            .opacity(subtitleOpacity)
    }

    // MARK: - Sound

    private func tone(_ id: SystemSoundID) {
        AudioServicesPlaySystemSound(id)
    }

    // MARK: - Animation Timeline

    private func runAnimation() {
        // ── 0.0s  Title slides up ──────────────────────────────────────
        at(0.00) {
            titleOpacity = 1
            titleY = 0
            tone(1016)          // Minuet — short musical ding
        }

        // ── 0.5–0.95s  Grid lines draw one by one ─────────────────────
        at(0.50) { vLine1 = 1; tone(1104) }
        at(0.65) { vLine2 = 1; tone(1104) }
        at(0.80) { hLine1 = 1; tone(1104) }
        at(0.95) { hLine2 = 1; tone(1104) }

        // ── 1.3–2.4s  Pieces animate in ───────────────────────────────
        for (i, (cell, piece)) in sequence.enumerated() {
            at(1.30 + Double(i) * 0.27) {
                // Alternate tap sounds for X vs O for variety
                tone(piece == .x ? 1104 : 1115)
                withAnimation(.spring(response: 0.30, dampingFraction: 0.46)) {
                    boardPieces[cell] = piece
                }
            }
        }

        // ── 2.75s  Win line draws + fanfare ───────────────────────────
        at(2.75) {
            tone(1025)          // Update / win chime
            winTrim = 1.0
        }
        at(3.05) {
            tone(1025)          // Second chime for emphasis
            withAnimation { winPulse = true }
        }

        // ── 3.4s  Subtitle fades in ────────────────────────────────────
        at(3.40) {
            withAnimation(.easeIn(duration: 0.55)) { subtitleOpacity = 1 }
        }

        // ── 4.4s  Fade out + hand off ─────────────────────────────────
        at(4.40) {
            withAnimation(.easeOut(duration: 0.65)) { viewOpacity = 0 }
        }
        at(5.00) { onComplete() }
    }

    private func at(_ seconds: Double, _ work: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }
}
