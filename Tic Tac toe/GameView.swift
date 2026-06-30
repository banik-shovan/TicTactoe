import SwiftUI
import Combine
import AVFoundation

// MARK: - Game View

struct GameView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var game: GameViewModel
    @EnvironmentObject var store: ProfileStore
    @Environment(\.horizontalSizeClass) var hSizeClass

    @State private var showDrawBanner = false
    @State private var resultSaved    = false
    @StateObject private var purchaseManager = RSPurchaseManager.shared
    @State private var resultTask: Task<Void, Never>? = nil

    private var xName: String { appState.xProfile?.name ?? "X" }
    private var oName: String { appState.oProfile?.name ?? "O" }
    private var currentName: String { game.current == .x ? xName : oName }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                GeometryReader { geo in
                    let isLandscape = geo.size.width > geo.size.height
                    if isLandscape {
                        HStack(spacing: 24) {
                            sideInfo.frame(maxWidth: geo.size.width * 0.35)
                            boardArea(size: min(geo.size.height * 0.9, 420))
                        }
                        .padding()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        VStack(spacing: 20) {
                            topBar
                            boardArea(size: min(geo.size.width * 0.92, 440))
                            statusArea
                        }
                        .padding()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }

                }

                // Predicted-draw banner — appears briefly before result view
                if showDrawBanner {
                    PredictedDrawBanner()
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.75).combined(with: .opacity),
                            removal:   .opacity
                        ))
                        .zIndex(10)
                }
            }
            .onChange(of: game.result) { _, newResult in
                switch newResult {
                case .won, .draw:
                    scheduleResult(newResult)
                case .playing:
                    resultTask?.cancel()
                    resultTask    = nil
                    resultSaved   = false
                    showDrawBanner = false
                }
            }
            .onChange(of: game.isPredictedDraw) { _, isPredDraw in
                guard isPredDraw else { return }
                withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) {
                    showDrawBanner = true
                }
                // Guaranteed path: also trigger result navigation for predicted draw,
                // in case onChange(of: game.result) fires in the same batch and loses the race.
                scheduleResult(.draw)
            }

            if !purchaseManager.isSubscribed {
                BannerAdView()
                    .frame(height: 60)
            }
        }
    }

    // Called from both onChange(of: game.result) and onChange(of: game.isPredictedDraw).
    // The resultSaved flag ensures saveResult + navigation happen exactly once per game.
    private func scheduleResult(_ result: GameResult) {
        guard !resultSaved else { return }
        resultSaved = true
        saveResult(result)
        resultTask?.cancel()
        resultTask = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: 1_800_000_000)
                appState.screen = .result
            } catch { /* task cancelled — user navigated away manually */ }
        }
    }

    private func saveResult(_ result: GameResult) {
        guard var xP = appState.xProfile, var oP = appState.oProfile else { return }
        let isHard  = appState.isHardMode
        let isComp  = appState.isVsComputer
        let isHuman = !isComp
        let xIsHuman = store.profiles.contains(where: { $0.id == xP.id })
        let oIsHuman = store.profiles.contains(where: { $0.id == oP.id })

        switch result {
        case .won(let winner, _):
            if winner == .x { xP.wins += 1; oP.losses += 1 }
            else             { oP.wins += 1; xP.losses += 1 }
            if xIsHuman {
                if isHuman     { winner == .x ? (xP.winsVsHuman += 1)  : (xP.lossesVsHuman += 1) }
                else if isHard { winner == .x ? (xP.winsVsHard += 1)   : (xP.lossesVsHard += 1) }
                else           { winner == .x ? (xP.winsVsNormal += 1) : (xP.lossesVsNormal += 1) }
            }
            if oIsHuman {
                if isHuman     { winner == .o ? (oP.winsVsHuman += 1)  : (oP.lossesVsHuman += 1) }
                else if isHard { winner == .o ? (oP.winsVsHard += 1)   : (oP.lossesVsHard += 1) }
                else           { winner == .o ? (oP.winsVsNormal += 1) : (oP.lossesVsNormal += 1) }
            }
        case .draw:
            xP.draws += 1; oP.draws += 1
            if xIsHuman {
                if isHuman { xP.drawsVsHuman += 1 }
                else if isHard { xP.drawsVsHard += 1 }
                else { xP.drawsVsNormal += 1 }
            }
            if oIsHuman {
                if isHuman { oP.drawsVsHuman += 1 }
                else if isHard { oP.drawsVsHard += 1 }
                else { oP.drawsVsNormal += 1 }
            }
        case .playing: return
        }
        store.update(xP); store.update(oP)
        appState.xProfile = xP; appState.oProfile = oP
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            // Home button
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                game.reset(startNew: false)
                appState.reset()
            } label: {
                Image(systemName: "house")
                    .font(.system(size: 14, weight: .black))
                    .foregroundColor(Color(hex: "1a1a1a"))
                    .frame(width: 36, height: 36)
                    .background(Color(hex: "1a1a1a").opacity(0.08))
                    .clipShape(Circle())
            }

            // Mode badge
            Text(appState.isHardMode ? "😈 HARD" : appState.isVsComputer ? "🤖 NORMAL" : "👥 2P")
                .font(.system(size: 11, weight: .black))
                .tracking(2)
                .foregroundColor(appState.isHardMode ? Color(hex: "EFEFEB") : Color(hex: "1a1a1a"))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(appState.isHardMode ? Color(hex: "C0392B") : Color(hex: "1a1a1a").opacity(0.08))
                .clipShape(Capsule())

            Spacer()

            Text("\(appState.boardSize)×\(appState.boardSize)")
                .font(.system(size: 11, weight: .black))
                .tracking(2)
                .foregroundColor(Color(hex: "1a1a1a"))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color(hex: "1a1a1a").opacity(0.08))
                .clipShape(Capsule())

            Spacer()

            // Reset game button
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                game.reset()
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 14, weight: .black))
                    .foregroundColor(Color(hex: "1a1a1a"))
                    .frame(width: 36, height: 36)
                    .background(Color(hex: "1a1a1a").opacity(0.08))
                    .clipShape(Circle())
            }
        }
    }

    private var sideInfo: some View {
        VStack(spacing: 20) {
            topBar
            playerCard(name: xName, symbol: "✕", color: Color(hex: "1a1a1a"),
                       isTurn: game.current == .x && !game.isThinking)
            playerCard(name: oName, symbol: "○", color: Color(hex: "C0392B"),
                       isTurn: game.current == .o && !game.isThinking)
            statusArea
        }
    }

    private func playerCard(name: String, symbol: String, color: Color, isTurn: Bool) -> some View {
        HStack(spacing: 12) {
            Text(symbol)
                .font(.system(size: 28, weight: .black))
                .foregroundColor(isTurn ? color : color.opacity(0.3))
                .scaleEffect(isTurn ? 1.1 : 1.0)
                .animation(.spring(response: 0.3, dampingFraction: 0.5), value: isTurn)

            VStack(alignment: .leading, spacing: 2) {
                Text(name.uppercased())
                    .font(.system(size: 13, weight: .black))
                    .tracking(1)
                    .foregroundColor(isTurn ? Color(hex: "1a1a1a") : Color(hex: "1a1a1a").opacity(0.3))
                    .lineLimit(1)
            }
            Spacer()
            if isTurn {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                    .transition(.scale)
            }
        }
        .padding(14)
        .background(isTurn ? Color(hex: "1a1a1a").opacity(0.07) : Color.clear)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(isTurn ? color.opacity(0.25) : Color.clear, lineWidth: 1.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .animation(.easeInOut(duration: 0.2), value: isTurn)
    }

    @ViewBuilder
    private func boardArea(size: CGFloat) -> some View {
        BoardGridView(game: game)
            .id(game.gameID)
            .frame(width: size, height: size)
    }

    private var statusArea: some View {
        VStack(spacing: 8) {
            if game.isThinking {
                HStack(spacing: 8) {
                    ProgressView().tint(Color(hex: "1a1a1a"))
                    Text("THINKING…")
                        .font(.system(size: 11, weight: .black))
                        .tracking(2)
                        .foregroundColor(Color(hex: "1a1a1a").opacity(0.4))
                }
            } else {
                switch game.result {
                case .playing:
                    HStack(spacing: 8) {
                        Circle()
                            .fill(game.current == .x ? Color(hex: "1a1a1a") : Color(hex: "C0392B"))
                            .frame(width: 7, height: 7)
                        Text("\(currentName.uppercased())'S TURN")
                            .font(.system(size: 11, weight: .black))
                            .tracking(2)
                            .foregroundColor(Color(hex: "1a1a1a").opacity(0.5))
                    }
                case .won(let p, _):
                    Text("\(p == .x ? xName : oName) WINS!")
                        .font(.system(size: 18, weight: .black))
                        .tracking(2)
                        .foregroundColor(p == .x ? Color(hex: "1a1a1a") : Color(hex: "C0392B"))
                case .draw:
                    Text("DRAW")
                        .font(.system(size: 18, weight: .black))
                        .tracking(3)
                        .foregroundColor(Color(hex: "1a1a1a"))
                }
            }

            if game.timerEnabled, case .playing = game.result, !game.isThinking {
                TimerBarView(timeLeft: game.timeLeft, total: 10)
                    .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: game.isThinking)
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: game.result == .playing)
    }
}

// MARK: - Predicted Draw Banner

struct PredictedDrawBanner: View {
    @State private var pulse  = false
    @State private var appear = false

    var body: some View {
        ZStack {
            // Blurred background
            Color(hex: "1a1a1a").opacity(0.45)
                .ignoresSafeArea()
                .blur(radius: 0)

            VStack(spacing: 20) {
                // Animated emoji
                Text("🤝")
                    .font(.system(size: 72))
                    .scaleEffect(pulse ? 1.12 : 0.95)
                    .animation(
                        .easeInOut(duration: 0.7).repeatForever(autoreverses: true),
                        value: pulse
                    )

                VStack(spacing: 8) {
                    Text("PREDICTED DRAW")
                        .font(.system(size: 13, weight: .black))
                        .tracking(3)
                        .foregroundColor(Color(hex: "EFEFEB").opacity(0.55))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 7)
                        .background(Color(hex: "EFEFEB").opacity(0.12))
                        .clipShape(Capsule())

                    Text("Nobody can win\nfrom here")
                        .font(.system(size: 28, weight: .black))
                        .tracking(0.5)
                        .multilineTextAlignment(.center)
                        .foregroundColor(Color(hex: "EFEFEB"))

                    Text("all winning lines are blocked")
                        .font(.system(size: 13, weight: .medium))
                        .tracking(0.5)
                        .foregroundColor(Color(hex: "EFEFEB").opacity(0.45))
                }
            }
            .scaleEffect(appear ? 1 : 0.8)
            .opacity(appear ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                appear = true
            }
            pulse = true
        }
    }
}

// MARK: - Timer Bar

struct TimerBarView: View {
    let timeLeft: Int
    let total: Int
    private var fraction: CGFloat { CGFloat(timeLeft) / CGFloat(total) }
    private var barColor: Color {
        if timeLeft > 6 { return Color(hex: "1a1a1a") }
        if timeLeft > 3 { return Color(hex: "E67E22") }
        return Color(hex: "C0392B")
    }

    var body: some View {
        VStack(spacing: 5) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: "1a1a1a").opacity(0.08))
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(barColor)
                        .frame(width: geo.size.width * fraction, height: 6)
                        .animation(.linear(duration: 1), value: timeLeft)
                }
            }
            .frame(height: 6)
            Text("\(timeLeft)S")
                .font(.system(size: 10, weight: .black))
                .tracking(2)
                .foregroundColor(barColor)
        }
        .padding(.horizontal, 24)
    }
}

// MARK: - Board Grid

struct BoardGridView: View {
    @ObservedObject var game: GameViewModel

    @State private var rippleScale:   CGFloat = 0.1
    @State private var rippleOpacity: Double  = 0.0

    var body: some View {
        GeometryReader { geo in
            let n         = game.boardSize
            let totalSize = min(geo.size.width, geo.size.height)
            let gap: CGFloat = n == 3 ? 12 : n == 4 ? 10 : 8
            let cell      = (totalSize - gap * CGFloat(n - 1)) / CGFloat(n)
            let centerRow = Double(n - 1) / 2.0
            let centerCol = Double(n - 1) / 2.0

            ZStack {
                VStack(spacing: gap) {
                    ForEach(0..<n, id: \.self) { row in
                        HStack(spacing: gap) {
                            ForEach(0..<n, id: \.self) { col in
                                let idx  = row * n + col
                                let dist = sqrt(
                                    pow(Double(row) - centerRow, 2) +
                                    pow(Double(col) - centerCol, 2)
                                )
                                if idx < game.board.count {
                                    CellView(
                                        player:      game.board[idx],
                                        isWinning:   game.winningLine.contains(idx),
                                        size:        cell,
                                        revealDelay: dist * 0.08,
                                        entryRow:    row,
                                        entryCol:    col,
                                        onTap:       { game.tap(idx) }
                                    )
                                }
                            }
                        }
                    }
                }
                .frame(width: totalSize, height: totalSize, alignment: .center)
                .frame(width: geo.size.width, height: geo.size.height)

                // Circular ripple on game start
                Circle()
                    .stroke(Color(hex: "1a1a1a").opacity(rippleOpacity), lineWidth: 2)
                    .frame(width: totalSize * rippleScale, height: totalSize * rippleScale)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    .allowsHitTesting(false)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .onAppear { triggerRipple() }
    }

    private func triggerRipple() {
        rippleScale   = 0.05
        rippleOpacity = 0.0
        withAnimation(.easeOut(duration: 0.55)) {
            rippleOpacity = 0.22
            rippleScale   = 0.85
        }
        withAnimation(.easeOut(duration: 0.55).delay(0.42)) {
            rippleOpacity = 0.0
            rippleScale   = 1.55
        }
    }
}

// MARK: - Cell View

struct CellView: View {
    let player:    BoardPlayer?
    let isWinning: Bool
    let size:      CGFloat
    var revealDelay: Double = 0
    var entryRow:    Int    = 0
    var entryCol:    Int    = 0
    let onTap: () -> Void

    // Symbol pop-in
    @State private var appeared = false
    // Board-entry dance
    @State private var revealed = false

    // Placement FX
    @State private var placedPlayer:  BoardPlayer? = nil
    @State private var flashOpacity:  Double  = 0
    @State private var rippleScale:   CGFloat = 0.9
    @State private var rippleOpacity: Double  = 0
    @State private var cellBounce:    CGFloat = 1.0

    // ── Colours ──────────────────────────────────────────────────────
    private var winColor: Color {
        guard let p = player else { return .clear }
        return p == .x ? Color(hex: "1a1a1a") : Color(hex: "C0392B")
    }
    private var placementColor: Color {
        guard let p = placedPlayer else { return .clear }
        return p == .x ? Color(hex: "1a1a1a") : Color(hex: "C0392B")
    }

    // ── Entry dance parameters ────────────────────────────────────────
    // Checkerboard: alternate ±12° per cell
    private var entryRotation: Double {
        ((entryRow + entryCol) % 2 == 0) ? 13.0 : -13.0
    }
    // Odd rows drop from above, even from below — creates a wave
    private var entryYOffset: CGFloat {
        entryRow % 2 == 0 ? -42 : 42
    }

    // ── Body ──────────────────────────────────────────────────────────
    var body: some View {
        Button(action: {
            guard player == nil else { return }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            onTap()
        }) {
            ZStack {
                // Ambient blur shadow
                RoundedRectangle(cornerRadius: size * 0.18)
                    .fill(Color(hex: "1a1a1a").opacity(0.09))
                    .blur(radius: 7)
                    .offset(x: 0, y: 6)

                // Hard 3D extrude
                RoundedRectangle(cornerRadius: size * 0.18)
                    .fill(Color(hex: "1a1a1a").opacity(0.24))
                    .offset(x: 4, y: 5)

                // Main face
                RoundedRectangle(cornerRadius: size * 0.18)
                    .fill(isWinning ? winColor.opacity(0.1) : Color(hex: "EFEFEB"))
                    .overlay(
                        RoundedRectangle(cornerRadius: size * 0.18)
                            .stroke(
                                isWinning ? winColor : Color(hex: "1a1a1a").opacity(0.13),
                                lineWidth: isWinning ? 2.5 : 1
                            )
                    )
                    .shadow(
                        color: Color(hex: "1a1a1a").opacity(isWinning ? 0 : 0.14),
                        radius: 4, x: 0, y: 3
                    )

                // ── Placement flash overlay ──
                RoundedRectangle(cornerRadius: size * 0.18)
                    .fill(placementColor.opacity(flashOpacity))

                // ── Symbol ──
                if let p = player {
                    ZStack {
                        ForEach(1..<5, id: \.self) { i in
                            Text(p == .x ? "✕" : "○")
                                .font(.system(size: size * 0.44, weight: .black))
                                .foregroundColor(
                                    (p == .x ? Color(hex: "1a1a1a") : Color(hex: "C0392B"))
                                        .opacity(0.07)
                                )
                                .offset(x: CGFloat(-i) * 0.8, y: CGFloat(i) * 0.8)
                        }
                        Text(p == .x ? "✕" : "○")
                            .font(.system(size: size * 0.44, weight: .black))
                            .foregroundColor(p == .x ? Color(hex: "1a1a1a") : Color(hex: "C0392B"))
                    }
                    // Extra-bouncy symbol pop with overshoot
                    .scaleEffect(appeared ? 1 : 0.04)
                    .rotationEffect(.degrees(appeared ? 0 : -40))
                    .onAppear {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.32)) {
                            appeared = true
                        }
                    }
                }

                // ── Placement ripple ring ──
                RoundedRectangle(cornerRadius: size * 0.18)
                    .stroke(placementColor, lineWidth: 2.5)
                    .scaleEffect(rippleScale)
                    .opacity(rippleOpacity)
                    .allowsHitTesting(false)
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(CellButtonStyle())
        // Placement bounce applied on top of button style
        .scaleEffect(cellBounce)
        .animation(.spring(response: 0.4, dampingFraction: 0.5), value: isWinning)
        .onChange(of: player) { newPlayer in
            appeared = false
            if let p = newPlayer {
                placedPlayer = p
                triggerPlacementFX()
            }
        }
        // ── Dancing board-entry ──
        // Low damping = multiple oscillations = "dancing" wobble before settling
        .scaleEffect(revealed ? 1.0 : 0.15)
        .rotationEffect(.degrees(revealed ? 0 : entryRotation))
        .offset(y: revealed ? 0 : entryYOffset)
        .opacity(revealed ? 1.0 : 0.0)
        .onAppear {
            withAnimation(
                .spring(response: 0.58, dampingFraction: 0.36)
                .delay(revealDelay)
            ) {
                revealed = true
            }
        }
    }

    // ── Placement effects ─────────────────────────────────────────────
    private func triggerPlacementFX() {
        // Squish → pop → settle
        cellBounce = 0.80
        withAnimation(.spring(response: 0.20, dampingFraction: 0.30)) {
            cellBounce = 1.16
        }
        withAnimation(.spring(response: 0.18, dampingFraction: 0.52).delay(0.16)) {
            cellBounce = 1.0
        }

        // Colour flash on cell face
        flashOpacity = 0.32
        withAnimation(.easeOut(duration: 0.34)) {
            flashOpacity = 0
        }

        // Expanding ring
        rippleScale   = 0.86
        rippleOpacity = 0.75
        withAnimation(.easeOut(duration: 0.48)) {
            rippleScale   = 1.55
            rippleOpacity = 0
        }
    }
}

// MARK: - Cell Button Style

struct CellButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.55), value: configuration.isPressed)
    }
}
