import SwiftUI

// MARK: - Welcome View  (no scroll — everything on one screen)

struct WelcomeView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var store: ProfileStore

    @State private var showAllStats = false
    @State private var showPurchase = false
    @StateObject private var purchaseManager = RSPurchaseManager.shared

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 12)

            // ── Classy hero ───────────────────────────────────────────
            heroSection

            Spacer(minLength: 16)

            // ── Controls ──────────────────────────────────────────────
            VStack(spacing: 9) {
                boardSizeRow
                timerRow
                modeDivider
                modeButton("2 PLAYERS",   sub: "Play with a friend",        danger: false) {
                    appState.isVsComputer = false; appState.isHardMode = false
                    appState.screen = .setupPlayer(1)
                }
                modeButton("VS COMPUTER", sub: "Normal difficulty",         danger: false) {
                    appState.isVsComputer = true; appState.isHardMode = false
                    appState.screen = .setupPlayer(1)
                }
                modeButton("HARDEST 😈",  sub: "Unbeatable MCTS / Minimax", danger: true) {
                    appState.isVsComputer = true; appState.isHardMode = true
                    appState.screen = .setupPlayer(1)
                }
                if !store.profiles.isEmpty { statsRow }
            }
            .padding(.horizontal, 22)

            Spacer(minLength: 12)
        }
        .sheet(isPresented: $showAllStats) { AllStatsView() }
        .fullScreenCover(isPresented: $showPurchase) {
            PurchaseView { showPurchase = false }
        }
    }

    // MARK: - Classy Hero

    private var heroSection: some View {
        VStack(spacing: 0) {

            // ── Continuously animated symbols ────────────────────────
            HStack(alignment: .center, spacing: 0) {
                Spacer()
                // ✕ floats UP · rotates CCW · grows · drifts left
                AnimatedMark(
                    symbol:      "✕",
                    color:       Color(hex: "1a1a1a"),
                    floatY:      -15,
                    driftX:      -5,
                    rotate:      -10,
                    scaleTarget: 1.12,
                    duration:    2.2,
                    delay:       0.0
                )
                Spacer().frame(width: 28)
                // ○ floats DOWN · rotates CW · shrinks · drifts right
                AnimatedMark(
                    symbol:      "○",
                    color:       Color(hex: "C0392B"),
                    floatY:      15,
                    driftX:      5,
                    rotate:      10,
                    scaleTarget: 0.90,
                    duration:    1.95,
                    delay:       0.28
                )
                Spacer()
            }
            .padding(.bottom, 14)

            // ── Ruled title ───────────────────────────────────────────
            HStack(spacing: 11) {
                hairline
                Text("TIC TAC TOE")
                    .font(.system(size: 21, weight: .black))
                    .tracking(7)
                    .foregroundColor(Color(hex: "1a1a1a"))
                    .fixedSize()
                hairline
            }

            // ── Ornamental sub-rule ───────────────────────────────────
            HStack(spacing: 7) {
                tinyRule
                Image(systemName: "diamond.fill")
                    .font(.system(size: 5))
                    .foregroundColor(Color(hex: "1a1a1a").opacity(0.22))
                tinyRule
            }
            .padding(.top, 5)

            // ── Subtitle ──────────────────────────────────────────────
            Text("choose  your  battle")
                .font(.system(size: 10, weight: .medium))
                .tracking(3)
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.34))
                .padding(.top, 6)
        }
        .padding(.horizontal, 22)
    }

    private var hairline: some View {
        Rectangle()
            .fill(Color(hex: "1a1a1a").opacity(0.16))
            .frame(height: 0.75)
    }

    private var tinyRule: some View {
        Rectangle()
            .fill(Color(hex: "1a1a1a").opacity(0.12))
            .frame(width: 28, height: 0.5)
    }

    // MARK: - Board Size

    private var boardSizeRow: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("BOARD SIZE")
                .font(.system(size: 10, weight: .black))
                .tracking(3)
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.35))
                .padding(.horizontal, 2)

            HStack(spacing: 8) {
                ForEach([3, 4, 5], id: \.self) { size in
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        appState.boardSize = size
                    } label: {
                        VStack(spacing: 2) {
                            Text("\(size)×\(size)")
                                .font(.system(size: 15, weight: .black))
                                .foregroundColor(appState.boardSize == size
                                    ? Color(hex: "EFEFEB") : Color(hex: "1a1a1a"))
                            Text(size == 3 ? "Classic" : size == 4 ? "Medium" : "Large")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(0.5)
                                .foregroundColor(appState.boardSize == size
                                    ? Color(hex: "EFEFEB").opacity(0.65)
                                    : Color(hex: "1a1a1a").opacity(0.32))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(appState.boardSize == size
                            ? Color(hex: "1a1a1a")
                            : Color(hex: "1a1a1a").opacity(0.07))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(NBButtonStyle())
                }
            }
        }
    }

    // MARK: - Timer Toggle

    private var timerRow: some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            appState.timerEnabled.toggle()
        } label: {
            HStack(spacing: 12) {
                Text("⏱").font(.system(size: 18))
                VStack(alignment: .leading, spacing: 1) {
                    Text("TIMER MODE")
                        .font(.system(size: 12, weight: .black))
                        .tracking(0.8)
                        .foregroundColor(Color(hex: "1a1a1a"))
                    Text("10 seconds per turn")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(Color(hex: "1a1a1a").opacity(0.38))
                }
                Spacer()
                ZStack {
                    Capsule()
                        .fill(appState.timerEnabled
                            ? Color(hex: "1a1a1a") : Color(hex: "1a1a1a").opacity(0.12))
                        .frame(width: 42, height: 24)
                    Circle()
                        .fill(Color(hex: "EFEFEB"))
                        .frame(width: 18)
                        .offset(x: appState.timerEnabled ? 9 : -9)
                        .animation(.spring(response: 0.28), value: appState.timerEnabled)
                }
            }
            .padding(13)
            .background(Color(hex: "1a1a1a").opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color(hex: "1a1a1a").opacity(appState.timerEnabled ? 0.2 : 0),
                            lineWidth: 1.5)
            )
        }
        .buttonStyle(NBButtonStyle())
    }

    // MARK: - Mode Divider

    private var modeDivider: some View {
        HStack(spacing: 10) {
            Rectangle().fill(Color(hex: "1a1a1a").opacity(0.1)).frame(height: 1)
            Text("MODE")
                .font(.system(size: 9, weight: .black))
                .tracking(3)
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.25))
            Rectangle().fill(Color(hex: "1a1a1a").opacity(0.1)).frame(height: 1)
        }
    }

    // MARK: - Mode Button

    private func modeButton(_ label: String, sub: String,
                             danger: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(.system(size: 13, weight: .black))
                        .tracking(0.5)
                        .foregroundColor(danger ? Color(hex: "EFEFEB") : Color(hex: "1a1a1a"))
                    Text(sub)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(danger
                            ? Color(hex: "EFEFEB").opacity(0.58)
                            : Color(hex: "1a1a1a").opacity(0.38))
                }
                Spacer()
                Text("→")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(danger
                        ? Color(hex: "EFEFEB").opacity(0.55)
                        : Color(hex: "1a1a1a").opacity(0.3))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(danger
                ? Color(hex: "C0392B")
                : Color(hex: "1a1a1a").opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(NBButtonStyle())
    }

    // MARK: - Player Stats

    private var statsRow: some View {
        Button {
            showAllStats = true
        } label: {
            HStack {
                Text("PLAYER STATS")
                    .font(.system(size: 12, weight: .black))
                    .tracking(1)
                    .foregroundColor(Color(hex: "1a1a1a"))
                Spacer()
                Text("→")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(Color(hex: "1a1a1a").opacity(0.35))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(Color(hex: "1a1a1a").opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(NBButtonStyle())
    }
}

// MARK: - Continuously animated game mark (hero symbols)

struct AnimatedMark: View {
    let symbol:      String
    let color:       Color
    let floatY:      CGFloat
    let driftX:      CGFloat
    let rotate:      Double
    let scaleTarget: CGFloat
    let duration:    Double
    let delay:       Double
    var size:        CGFloat = 66   // configurable — larger on iPad

    // Idle float
    @State private var peak            = false
    // Burst particles
    @State private var particles:       [MarkParticle] = []
    @State private var burstGeneration = 0
    // Drag
    @State private var dragOffset      = CGSize.zero
    @State private var dragTilt:        Double = 0
    @State private var isDragging      = false

    var body: some View {
        ZStack {
            // ── Ambient floor shadow (soft blur beneath the symbol) ──
            Text(symbol)
                .font(.system(size: 66, weight: .black))
                .foregroundColor(color.opacity(isDragging ? 0.22 : 0.10))
                .blur(radius: isDragging ? 18 : 10)
                .offset(x: isDragging ? 10 : 5,
                        y: isDragging ? 22 : 12)
                .scaleEffect(x: 1.0, y: 0.38)    // flatten to a "floor" ellipse

            // ── 3D extrude layers (14 layers, gradient opacity) ──────
            // Layers closer to the front are denser; edge layers are faint.
            // Together they read as solid extruded thickness.
            ForEach(1..<15, id: \.self) { i in
                let depth: CGFloat = isDragging ? 3.0 : (peak ? 2.1 : 1.05)
                // Opacity ramp: front layers more opaque, back layers faint
                let opacity = Double(15 - i) / 15.0 *
                              (isDragging ? 0.10 : (peak ? 0.082 : 0.065))
                Text(symbol)
                    .font(.system(size: 66, weight: .black))
                    .foregroundColor(color.opacity(opacity))
                    .offset(x: CGFloat(-i) * depth, y: CGFloat(i) * depth)
            }

            // ── Front face ──────────────────────────────────────────
            Text(symbol)
                .font(.system(size: 66, weight: .black))
                .foregroundColor(color)

            // ── Specular highlight (light catching the top-left edge) ─
            Text(symbol)
                .font(.system(size: 66, weight: .black))
                .foregroundColor(.white.opacity(isDragging ? 0.38 : 0.22))
                .offset(x: -1.8, y: -2.5)
                .blendMode(.overlay)

            // ── Burst particles ─────────────────────────────────────
            ForEach(particles) { p in
                MarkParticleView(particle: p, symbol: symbol, color: color)
                    .allowsHitTesting(false)
            }
        }
        // Float + drag offsets are additive — symbol stays alive while held
        .offset(
            x: (peak ? driftX : 0) + dragOffset.width,
            y: (peak ? floatY : 0) + dragOffset.height
        )
        .rotationEffect(.degrees((peak ? rotate : 0) + dragTilt))
        // Scale: lifts when held, shrinks / grows on float peak
        .scaleEffect(isDragging ? 1.22 : (peak ? scaleTarget : 1.0))
        // Soft glow shadow appears while held (lifted-off-screen feel)
        .shadow(
            color: color.opacity(isDragging ? 0.30 : 0),
            radius: isDragging ? 22 : 0,
            x: dragOffset.width * 0.08,
            y: isDragging ? 14 : 0
        )
        // Float animation — continuous, independent of drag
        .animation(
            .easeInOut(duration: duration).delay(delay).repeatForever(autoreverses: true),
            value: peak
        )
        // Scale + glow animate when isDragging toggles
        .animation(.spring(response: 0.28, dampingFraction: 0.62), value: isDragging)
        .onAppear { peak = true }
        // Short-press → particle burst  (fires for taps, not full drags)
        .onTapGesture { burst() }
        // ── Drag to move + release to snap back ─────────────────────
        .gesture(
            DragGesture(minimumDistance: 6)
                .onChanged { val in
                    if !isDragging {
                        isDragging = true
                        // "Pick-up" haptic
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }
                    // Symbol follows finger with a tiny interactive spring
                    withAnimation(.interactiveSpring(response: 0.16, dampingFraction: 0.78)) {
                        dragOffset = val.translation
                        // Tilt proportional to horizontal drag (max ±18°)
                        dragTilt   = Double(val.translation.width).clamped(to: -130...130) * 0.14
                    }
                }
                .onEnded { _ in
                    isDragging = false
                    playReleaseSound()
                    // "Release" haptic — heavy thud then a soft bounce echo
                    UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }
                    // Very bouncy spring-back (low damping = multiple oscillations)
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.22)) {
                        dragOffset = .zero
                        dragTilt   = 0
                    }
                }
        )
    }

    // MARK: – Tap burst

    private func burst() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let gen = burstGeneration + 1
        burstGeneration = gen
        let count = 14
        let newParticles = (0..<count).map { i -> MarkParticle in
            let angle   = (Double(i) / Double(count)) * 2 * .pi
            let speed   = CGFloat.random(in: 52...100)
            let gravity = CGFloat.random(in: 22...48)
            return MarkParticle(
                endX:       CGFloat(cos(angle)) * speed,
                endY:       CGFloat(sin(angle)) * speed + gravity,
                size:       CGFloat.random(in: 9...17),
                rotation:   Double.random(in: -280...280),
                startDelay: Double.random(in: 0...0.07)
            )
        }
        particles.append(contentsOf: newParticles)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            if burstGeneration == gen { particles.removeAll() }
        }
    }

    // MARK: – Spring-release sound
    // Two overlapping system tones simulate a physical "boing":
    // short metallic impact → musical ring-out
    private func playReleaseSound() {
        SoundManager.shared.play(.tap)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            SoundManager.shared.play(.tap)
        }
    }
}

// MARK: - Particle model

struct MarkParticle: Identifiable {
    let id         = UUID()
    let endX:       CGFloat
    let endY:       CGFloat
    let size:       CGFloat
    let rotation:   Double
    let startDelay: Double
}

// MARK: - Particle view

struct MarkParticleView: View {
    let particle: MarkParticle
    let symbol:   String
    let color:    Color

    @State private var launched = false

    var body: some View {
        Text(symbol)
            .font(.system(size: particle.size, weight: .black))
            .foregroundColor(color.opacity(launched ? 0 : 1))
            .scaleEffect(launched ? 0.15 : 1.0)
            .offset(x: launched ? particle.endX : 0,
                    y: launched ? particle.endY : 0)
            .rotationEffect(.degrees(launched ? particle.rotation : 0))
            .onAppear {
                // Short stagger, then spring-launch
                DispatchQueue.main.asyncAfter(deadline: .now() + particle.startDelay) {
                    withAnimation(.spring(response: 0.52, dampingFraction: 0.46)) {
                        launched = true
                    }
                }
            }
    }
}

// MARK: - Not Boring Button Style (used across the app)

struct NBButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.6),
                       value: configuration.isPressed)
    }
}

// MARK: - ModeButton (legacy compatibility)

struct ModeButton: View {
    let icon: String; let title: String; let subtitle: String
    let color: Color;  let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon).font(.title2).foregroundColor(color).frame(width: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).foregroundColor(Color(hex: "1a1a1a"))
                    Text(subtitle).font(.caption).foregroundColor(Color(hex: "1a1a1a").opacity(0.5))
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(Color(hex: "1a1a1a").opacity(0.3))
            }
            .padding(18)
            .background(Color(hex: "1a1a1a").opacity(0.07))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(NBButtonStyle())
    }
}
