import SwiftUI

struct ContentView: View {
    @StateObject private var appState = AppState()
    @StateObject private var game = GameViewModel()
    @StateObject private var store = ProfileStore()
    @StateObject private var interstitialAd = InterstitialAdManager()

    @State private var showSplash = true

    var body: some View {
        ZStack {
            // Main app (always mounted so state is ready)
            Group {
                switch appState.screen {
                case .welcome:
                    WelcomeView()
                        .background(Color(hex: "EFEFEB").ignoresSafeArea())
                case .setupPlayer(let num):
                    PlayerSetupView(playerNumber: num)
                        .background(Color(hex: "EFEFEB").ignoresSafeArea())
                case .chooseXO:
                    ChooseXOView()
                        .background(Color(hex: "EFEFEB").ignoresSafeArea())
                case .game:
                    GameView()
                        .background(Color(hex: "EFEFEB").ignoresSafeArea())
                case .result:
                    ResultView()
                case .stats(let profile):
                    PlayerStatsView(profile: profile)
                }
            }
            .environmentObject(appState)
            .environmentObject(game)
            .environmentObject(store)
            .environmentObject(interstitialAd)

            // Splash overlay — shown once per launch, handles its own fade-out
            if showSplash {
                SplashView {
                    showSplash = false
                }
                .zIndex(1)
            }
        }
        .onAppear {
            interstitialAd.load()
        }
    }
}
