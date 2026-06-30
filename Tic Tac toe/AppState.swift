import SwiftUI
import Combine
// MARK: - App State

class AppState: ObservableObject {
    @Published var screen: AppScreen = .welcome
    @Published var isVsComputer = false
    @Published var isHardMode = false
    @Published var boardSize: Int = 3
    @Published var timerEnabled: Bool = false
    @Published var player1: PlayerProfile? = nil
    @Published var player2: PlayerProfile? = nil
    @Published var xProfile: PlayerProfile? = nil
    @Published var oProfile: PlayerProfile? = nil

    var computerProfile: PlayerProfile {
        PlayerProfile(name: PlayerProfile.computerNames.randomElement()!)
    }

    func reset() {
        screen = .welcome
        player1 = nil; player2 = nil
        xProfile = nil; oProfile = nil
        isVsComputer = false; isHardMode = false
        boardSize = 3; timerEnabled = false
    }

    func back() {
        switch screen {
        case .setupPlayer(1): screen = .welcome
        case .setupPlayer:    screen = .setupPlayer(1)
        case .chooseXO:       screen = isVsComputer ? .setupPlayer(1) : .setupPlayer(2)
        case .game:           screen = .welcome
        case .result:         screen = .welcome
        default:              screen = .welcome
        }
    }
}
