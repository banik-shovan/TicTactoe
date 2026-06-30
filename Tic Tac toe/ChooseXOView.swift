import SwiftUI

// MARK: - Choose X/O View

struct ChooseXOView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var game: GameViewModel
    @EnvironmentObject var interstitialAd: InterstitialAdManager

    @State private var p1IsX = true
    @State private var swapAngle: Double = 0

    private var p1Name: String { appState.player1?.name ?? "Player 1" }
    private var p2Name: String { appState.player2?.name ?? "Player 2" }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Spacer(minLength: 0)
            headerSection
            Spacer(minLength: 0)
            cardsSection
            Spacer(minLength: 0)
            startButton
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                appState.back()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .black))
                    Text("Back")
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.45))
            }
            Spacer()
            Text("FINAL STEP")
                .font(.system(size: 10, weight: .black))
                .tracking(2)
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.28))
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .padding(.bottom, 8)
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 8) {
            Text("CHOOSE SYMBOLS")
                .font(.system(size: 10, weight: .black))
                .tracking(3)
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.35))
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Color(hex: "1a1a1a").opacity(0.07))
                .clipShape(Capsule())

            Text("Who plays as ✕?")
                .font(.system(size: 28, weight: .black))
                .foregroundColor(Color(hex: "1a1a1a"))

            Text("✕ always goes first")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.35))
        }
        .padding(.vertical, 8)
    }

    // MARK: - Cards + Swap

    private var cardsSection: some View {
        VStack(spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                XOPlayerCard(
                    name: p1Name,
                    symbol: p1IsX ? "✕" : "○",
                    isX: p1IsX
                ) {
                    swap()
                }

                swapButton

                XOPlayerCard(
                    name: p2Name,
                    symbol: p1IsX ? "○" : "✕",
                    isX: !p1IsX
                ) {
                    swap()
                }
            }
            .padding(.horizontal, 24)

            Text("Tap a card or ⇄ to swap")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.28))
        }
    }

    private var swapButton: some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            swap()
        } label: {
            ZStack {
                Circle()
                    .fill(Color(hex: "1a1a1a").opacity(0.07))
                    .frame(width: 44, height: 44)
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 15, weight: .black))
                    .foregroundColor(Color(hex: "1a1a1a").opacity(0.6))
                    .rotationEffect(.degrees(swapAngle))
            }
        }
        .buttonStyle(NBButtonStyle())
    }

    // MARK: - Start Button

    private var startButton: some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            setupAndStartGame()
        } label: {
            HStack(spacing: 10) {
                Text("START GAME")
                    .font(.system(size: 15, weight: .black))
                    .tracking(2)
                Text("→")
                    .font(.system(size: 18, weight: .black))
            }
            .foregroundColor(Color(hex: "EFEFEB"))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Color(hex: "1a1a1a"))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(NBButtonStyle())
        .padding(.horizontal, 24)
        .padding(.bottom, 48)
        .padding(.top, 8)
    }

    // MARK: - Helpers

    private func swap() {
        withAnimation(.spring(response: 0.38, dampingFraction: 0.62)) {
            p1IsX.toggle()
            swapAngle += 180
        }
    }

    private func setupAndStartGame() {
        guard let p1 = appState.player1, let p2 = appState.player2 else { return }
        let xProf = p1IsX ? p1 : p2
        let oProf = p1IsX ? p2 : p1
        appState.xProfile = xProf
        appState.oProfile = oProf
        game.vsComputer   = appState.isVsComputer
        game.difficulty   = appState.isHardMode ? .unbeatable : .normal
        game.boardSize    = appState.boardSize
        game.timerEnabled = appState.timerEnabled
        if appState.isVsComputer {
            game.computerSide = p2.id == xProf.id ? .x : .o
        }
        // Show ad first; start the game only after the ad is dismissed (or immediately if no ad)
        interstitialAd.present {
            game.reset()
            appState.screen = .game
        }
    }
}

// MARK: - X/O Player Card

struct XOPlayerCard: View {
    let name: String
    let symbol: String
    let isX: Bool
    let onTap: () -> Void

    private var accent: Color { isX ? Color(hex: "1a1a1a") : Color(hex: "C0392B") }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 14) {

                // 3D extruded symbol
                ZStack {
                    ForEach(1..<7, id: \.self) { i in
                        Text(symbol)
                            .font(.system(size: 72, weight: .black))
                            .foregroundColor(accent.opacity(0.06))
                            .offset(x: CGFloat(-i) * 1.1, y: CGFloat(i) * 1.1)
                    }
                    Text(symbol)
                        .font(.system(size: 72, weight: .black))
                        .foregroundColor(accent)
                }
                .frame(height: 90)

                // Thin divider
                Rectangle()
                    .fill(accent.opacity(0.12))
                    .frame(height: 1)
                    .padding(.horizontal, 12)

                // Player name
                Text(name.uppercased())
                    .font(.system(size: 12, weight: .black))
                    .tracking(1.5)
                    .foregroundColor(Color(hex: "1a1a1a"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 8)

                // First / Second badge
                HStack(spacing: 5) {
                    if isX {
                        Circle()
                            .fill(accent)
                            .frame(width: 5, height: 5)
                    }
                    Text(isX ? "GOES FIRST" : "GOES SECOND")
                        .font(.system(size: 9, weight: .black))
                        .tracking(1.2)
                        .foregroundColor(isX ? accent : Color(hex: "1a1a1a").opacity(0.22))
                }
                .padding(.bottom, 2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .padding(.horizontal, 10)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(accent.opacity(0.055))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(accent.opacity(0.2), lineWidth: 1.5)
            )
        }
        .buttonStyle(NBButtonStyle())
        .animation(.spring(response: 0.38, dampingFraction: 0.62), value: isX)
        .animation(.spring(response: 0.38, dampingFraction: 0.62), value: symbol)
    }
}
