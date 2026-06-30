import SwiftUI

// MARK: - Result View

struct ResultView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var game: GameViewModel
    @EnvironmentObject var interstitialAd: InterstitialAdManager

    private var xName: String { appState.xProfile?.name ?? "X" }
    private var oName: String { appState.oProfile?.name ?? "O" }

    @State private var appeared  = false
    @State private var particles: [ResultParticle] = []
    @State private var screenH: CGFloat = 852
    @StateObject private var purchaseManager = RSPurchaseManager.shared

    private var isDraw: Bool {
        if case .draw = game.result { return true }
        return false
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                // Background tint shifts with mood
                (isDraw ? Color(hex: "E8E8E4") : Color(hex: "EFEFEB"))
                    .ignoresSafeArea()
                    .animation(.easeInOut(duration: 0.6), value: isDraw)

                // ── Mood-driven particle layer ──────────────────────────
                ForEach(particles) { p in
                    if isDraw {
                        SadParticle(particle: p)
                    } else {
                        HappyConfetti(particle: p, screenH: screenH)
                    }
                }

                // ── Content ─────────────────────────────────────────────
                VStack(spacing: 0) {
                    Spacer()

                    symbolSection
                        .offset(y: appeared ? 0 : 70)
                        .opacity(appeared ? 1 : 0)
                        .animation(.spring(response: 0.55, dampingFraction: 0.62), value: appeared)

                    VStack(spacing: 8) {
                        resultBadge
                        resultTitle
                        resultSubtitle
                    }
                    .padding(.top, 18)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)
                    .animation(.spring(response: 0.5, dampingFraction: 0.7).delay(0.14), value: appeared)

                    if let x = appState.xProfile, let o = appState.oProfile {
                        HStack(spacing: 12) {
                            miniStat(name: x.name, w: x.wins, l: x.losses, d: x.draws)
                            miniStat(name: o.name, w: o.wins, l: o.losses, d: o.draws)
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 28)
                        .opacity(appeared ? 1 : 0)
                        .animation(.easeOut(duration: 0.4).delay(0.28), value: appeared)
                    }

                    Spacer()
                    buttonSection
                        .opacity(appeared ? 1 : 0)
                        .animation(.easeOut(duration: 0.4).delay(0.38), value: appeared)
                }
            }
            .onAppear {
                captureScreenH()
                spawnParticles()
                withAnimation { appeared = true }
            }

            if !purchaseManager.isSubscribed {
                BannerAdView()
                    .frame(height: 60)
            }
        }
    }

    // MARK: - Screen height

    private func captureScreenH() {
        let s = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen
        screenH = s?.bounds.height ?? 852
    }

    // MARK: - Giant 3D symbol

    @ViewBuilder
    private var symbolSection: some View {
        switch game.result {
        case .won(let p, _):
            let sym = p == .x ? "✕" : "○"
            let col = p == .x ? Color(hex: "1a1a1a") : Color(hex: "C0392B")
            ZStack {
                ForEach(1..<10, id: \.self) { i in
                    Text(sym)
                        .font(.system(size: 150, weight: .black))
                        .foregroundColor(col.opacity(0.055))
                        .offset(x: CGFloat(-i) * 1.5, y: CGFloat(i) * 1.5)
                }
                Text(sym)
                    .font(.system(size: 150, weight: .black))
                    .foregroundColor(col)
            }
        case .draw:
            ZStack {
                ForEach(1..<8, id: \.self) { i in
                    Text("=")
                        .font(.system(size: 150, weight: .black))
                        .foregroundColor(Color(hex: "1a1a1a").opacity(0.055))
                        .offset(x: CGFloat(-i) * 1.5, y: CGFloat(i) * 1.5)
                }
                Text("=")
                    .font(.system(size: 150, weight: .black))
                    .foregroundColor(Color(hex: "1a1a1a").opacity(0.55))
            }
        case .playing:
            EmptyView()
        }
    }

    // MARK: - Badge

    @ViewBuilder
    private var resultBadge: some View {
        let (label, fg, bg) = badgeInfo
        Text(label)
            .font(.system(size: 10, weight: .black))
            .tracking(3)
            .foregroundColor(fg)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(bg)
            .clipShape(Capsule())
    }

    private var badgeInfo: (String, Color, Color) {
        switch game.result {
        case .won(let p, _):
            let computerWon = appState.isVsComputer && p == game.computerSide
            if computerWon {
                return ("GAME OVER",
                        Color(hex: "EFEFEB"),
                        Color(hex: "C0392B"))
            } else if appState.isVsComputer && appState.isHardMode {
                return ("LEGENDARY",
                        Color(hex: "EFEFEB"),
                        Color(hex: "1a1a1a"))
            } else {
                return ("VICTORY",
                        Color(hex: "1a1a1a").opacity(0.5),
                        Color(hex: "1a1a1a").opacity(0.08))
            }
        case .draw:
            let label = game.isPredictedDraw ? "PREDICTED DRAW" : "STALEMATE"
            return (label,
                    Color(hex: "1a1a1a").opacity(0.4),
                    Color(hex: "1a1a1a").opacity(0.07))
        case .playing:
            return ("", .clear, .clear)
        }
    }

    // MARK: - Title

    @ViewBuilder
    private var resultTitle: some View {
        switch game.result {
        case .won(let p, _):
            let winner = p == .x ? xName : oName
            let computerWon = appState.isVsComputer && p == game.computerSide
            Text(computerWon ? "\(winner) wins" : "\(winner) wins!")
                .font(.system(size: 34, weight: .black))
                .foregroundColor(Color(hex: "1a1a1a"))
                .multilineTextAlignment(.center)
        case .draw:
            Text("It's a Draw")
                .font(.system(size: 34, weight: .black))
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.7))
        case .playing:
            EmptyView()
        }
    }

    // MARK: - Subtitle

    @ViewBuilder
    private var resultSubtitle: some View {
        switch game.result {
        case .won(let p, _):
            let computerWon = appState.isVsComputer && p == game.computerSide
            let isHard      = appState.isHardMode
            let isComp      = appState.isVsComputer
            Text(winSubtitle(computerWon: computerWon, isHard: isHard, isComp: isComp))
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.42))
                .multilineTextAlignment(.center)
        case .draw:
            Text(game.isPredictedDraw
                 ? "all winning lines were blocked 🔒"
                 : "so close… yet so far 😔")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.38))
        case .playing:
            EmptyView()
        }
    }

    private func winSubtitle(computerWon: Bool, isHard: Bool, isComp: Bool) -> String {
        if computerWon {
            return isHard ? "the AI remains undefeated 😈" : "the machine strikes back 🤖"
        }
        if isComp {
            return isHard ? "you beat the UNBEATABLE! 🏆" : "you outsmarted the bot! 🤖"
        }
        return ["what a battle! 🔥",
                "absolute domination 💪",
                "that was electric ⚡",
                "the crowd goes wild! 🎉",
                "flawless victory 🏆"].randomElement()!
    }

    // MARK: - Mini stats

    private func miniStat(name: String, w: Int, l: Int, d: Int) -> some View {
        VStack(spacing: 8) {
            Text(name.uppercased())
                .font(.system(size: 10, weight: .black))
                .tracking(2)
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.38))
                .lineLimit(1)
            HStack(spacing: 16) {
                statNum("W", value: w, color: Color(hex: "27AE60"))
                statNum("L", value: l, color: Color(hex: "C0392B"))
                statNum("D", value: d, color: Color(hex: "E67E22"))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(Color(hex: "1a1a1a").opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func statNum(_ label: String, value: Int, color: Color) -> some View {
        VStack(spacing: 2) {
            Text("\(value)").font(.system(size: 22, weight: .black)).foregroundColor(color)
            Text(label)
                .font(.system(size: 9, weight: .black)).tracking(1)
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.3))
        }
    }

    // MARK: - Buttons

    private var buttonSection: some View {
        VStack(spacing: 12) {
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                // Show ad, then start new round only after ad dismissed
                interstitialAd.present {
                    game.reset()
                    appState.screen = .game
                }
            } label: {
                Text("PLAY AGAIN")
                    .font(.system(size: 15, weight: .black)).tracking(2)
                    .foregroundColor(Color(hex: "EFEFEB"))
                    .frame(maxWidth: .infinity).padding(.vertical, 18)
                    .background(Color(hex: "1a1a1a"))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(NBButtonStyle())

            HStack(spacing: 12) {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    game.reset(startNew: false); appState.screen = .chooseXO
                } label: {
                    Text("CHANGE PLAYERS")
                        .font(.system(size: 12, weight: .black)).tracking(1)
                        .foregroundColor(Color(hex: "1a1a1a"))
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(Color(hex: "1a1a1a").opacity(0.07))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(NBButtonStyle())

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    game.reset(startNew: false); appState.reset()
                } label: {
                    Text("MAIN MENU")
                        .font(.system(size: 12, weight: .black)).tracking(1)
                        .foregroundColor(Color(hex: "1a1a1a"))
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(Color(hex: "1a1a1a").opacity(0.07))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(NBButtonStyle())
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 48)
    }

    // MARK: - Spawn particles

    private func spawnParticles() {
        let s = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen
        let sw = s?.bounds.width  ?? 393
        let sh = s?.bounds.height ?? 852

        switch game.result {

        // ── WIN: bright falling confetti ──────────────────────────
        case .won(let p, _):
            let accent: Color = p == .x ? Color(hex: "1a1a1a") : Color(hex: "C0392B")
            let palette: [Color] = [
                accent,
                accent.opacity(0.6),
                Color(hex: "F1C40F"),
                Color(hex: "F1C40F").opacity(0.65),
                Color(hex: "27AE60").opacity(0.7),
                accent.opacity(0.35)
            ]
            particles = (0..<42).map { i in
                ResultParticle(
                    position:     CGPoint(x: CGFloat.random(in: 8...(sw - 8)), y: 0),
                    color:        palette.randomElement()!,
                    size:         CGFloat.random(in: 6...17),
                    delay:        Double.random(in: 0...4.5),
                    isRect:       i % 3 != 0,
                    // happy
                    fallDuration: Double.random(in: 3.5...6.5),
                    spinDuration: Double.random(in: 1.8...4.0),
                    driftAmount:  CGFloat.random(in: -28...28),
                    // sad (unused for win)
                    bobAmount:    0, bobDuration: 1, pulseMin: 1, pulseMax: 1
                )
            }

        // ── DRAW: slow sad teardrops ───────────────────────────────
        case .draw:
            let palette: [Color] = [
                Color(hex: "95A5A6"),
                Color(hex: "7F8C8D").opacity(0.7),
                Color(hex: "BDC3C7"),
                Color(hex: "1a1a1a").opacity(0.18),
                Color(hex: "AAB7B8").opacity(0.8)
            ]
            particles = (0..<30).map { i in
                ResultParticle(
                    position:     CGPoint(
                        x: CGFloat.random(in: 12...(sw - 12)),
                        y: CGFloat.random(in: 0...(sh * 0.85))
                    ),
                    color:        palette.randomElement()!,
                    size:         CGFloat.random(in: 5...14),
                    delay:        Double.random(in: 0...2.0),
                    isRect:       i % 4 == 0,
                    // sad
                    fallDuration: Double.random(in: 7.0...13.0),
                    spinDuration: Double.random(in: 6.0...10.0),
                    driftAmount:  CGFloat.random(in: -8...8),
                    bobAmount:    CGFloat.random(in: 12...28),
                    bobDuration:  Double.random(in: 2.8...5.0),
                    pulseMin:     CGFloat.random(in: 0.78...0.88),
                    pulseMax:     CGFloat.random(in: 1.10...1.20)
                )
            }

        case .playing:
            particles = []
        }
    }
}

// MARK: - Happy Confetti (win — falls from top, rotates, colorful)

struct HappyConfetti: View {
    let particle: ResultParticle
    let screenH: CGFloat

    @State private var fallingY: CGFloat = 0
    @State private var rotation: Double  = 0
    @State private var driftX:   CGFloat = 0

    var body: some View {
        Group {
            if particle.isRect {
                RoundedRectangle(cornerRadius: 2)
                    .fill(particle.color)
                    .frame(width: particle.size * 0.50, height: particle.size * 1.45)
            } else {
                Circle()
                    .fill(particle.color)
                    .frame(width: particle.size, height: particle.size)
            }
        }
        .rotationEffect(.degrees(rotation))
        // fallingY is the absolute Y; xPos is the fixed column
        .position(x: particle.position.x + driftX, y: fallingY)
        .onAppear {
            // Start above screen
            fallingY = -(particle.size + 10)

            // Fall to below screen, repeat forever (jump happens off-screen ✓)
            DispatchQueue.main.asyncAfter(deadline: .now() + particle.delay) {
                withAnimation(
                    .linear(duration: particle.fallDuration)
                    .repeatForever(autoreverses: false)
                ) {
                    fallingY = screenH + particle.size + 40
                }
                withAnimation(
                    .linear(duration: particle.spinDuration)
                    .repeatForever(autoreverses: false)
                ) {
                    rotation = 360
                }
            }
            // Horizontal drift runs independently (starts immediately)
            DispatchQueue.main.asyncAfter(deadline: .now() + particle.delay * 0.3) {
                withAnimation(
                    .easeInOut(duration: particle.fallDuration * 0.35)
                    .repeatForever(autoreverses: true)
                ) {
                    driftX = particle.driftAmount
                }
            }
        }
    }
}

// MARK: - Sad Particle (draw — droops, slow, pulsing, gray)

struct SadParticle: View {
    let particle: ResultParticle

    @State private var dropOffset: CGFloat = 0   // slowly falls
    @State private var pulse:      CGFloat = 1.0 // breathing scale
    @State private var driftX:     CGFloat = 0
    @State private var spinAngle:  Double  = 0

    var body: some View {
        Group {
            if particle.isRect {
                // Teardrop shape: narrow oval
                Capsule()
                    .fill(particle.color)
                    .frame(width: particle.size * 0.45, height: particle.size * 1.5)
            } else {
                Circle()
                    .fill(particle.color)
                    .frame(width: particle.size, height: particle.size)
            }
        }
        .scaleEffect(pulse)
        .rotationEffect(.degrees(spinAngle))
        .offset(x: driftX, y: dropOffset)
        .position(particle.position)
        .onAppear {
            // Slowly droop downward and loop
            withAnimation(
                .easeIn(duration: particle.fallDuration)
                .repeatForever(autoreverses: false)
                .delay(particle.delay)
            ) {
                dropOffset = particle.bobAmount      // drifts DOWN (positive = down)
            }

            // Breathing pulse: shrink → grow → repeat
            withAnimation(
                .easeInOut(duration: particle.bobDuration)
                .repeatForever(autoreverses: true)
                .delay(particle.delay)
            ) {
                pulse = particle.pulseMin
            }

            // Very slow horizontal sway
            withAnimation(
                .easeInOut(duration: particle.bobDuration * 1.6)
                .repeatForever(autoreverses: true)
                .delay(particle.delay + 0.4)
            ) {
                driftX = particle.driftAmount
            }

            // Very slow spin (listless, heavy)
            if particle.spinDuration > 0 {
                withAnimation(
                    .linear(duration: particle.spinDuration)
                    .repeatForever(autoreverses: false)
                    .delay(particle.delay)
                ) {
                    spinAngle = particle.isRect ? 180 : 0
                }
            }
        }
    }
}

// MARK: - Result Particle model

struct ResultParticle: Identifiable {
    let id            = UUID()
    let position:     CGPoint
    let color:        Color
    let size:         CGFloat
    let delay:        Double
    let isRect:       Bool
    // Shared (meaning differs by mood)
    let fallDuration: Double   // happy: fall speed   | sad: droop speed
    let spinDuration: Double   // happy: spin speed   | sad: slow spin
    let driftAmount:  CGFloat  // happy: wide sway    | sad: tiny sway
    // Sad only
    let bobAmount:    CGFloat  // how far it droops down
    let bobDuration:  Double   // breathing speed
    let pulseMin:     CGFloat  // min scale for breathing
    let pulseMax:     CGFloat  // max scale for breathing (unused currently)
}
