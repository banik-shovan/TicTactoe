import AudioToolbox
import SwiftUI

// MARK: - Player Profile

struct PlayerProfile: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var wins: Int = 0
    var losses: Int = 0
    var draws: Int = 0
    var totalGames: Int { wins + losses + draws }
    var winsVsNormal: Int = 0
    var lossesVsNormal: Int = 0
    var drawsVsNormal: Int = 0
    var winsVsHard: Int = 0
    var lossesVsHard: Int = 0
    var drawsVsHard: Int = 0
    var winsVsHuman: Int = 0
    var lossesVsHuman: Int = 0
    var drawsVsHuman: Int = 0
    var winRate: Int {
        totalGames == 0 ? 0 : Int((Double(wins) / Double(totalGames)) * 100)
    }
    static let computerNames = ["HAL-9000", "ARIA", "NOVA", "ZETA", "BYTE"]
}

// MARK: - Board Player

enum BoardPlayer: String, Equatable {
    case x = "X", o = "O"
    var next: BoardPlayer { self == .x ? .o : .x }
    var color: Color { self == .x ? .blue : .red }
    var sfSymbol: String { self == .x ? "xmark" : "circle" }
}

// MARK: - Game Difficulty

enum GameDifficulty { case normal, unbeatable }

// MARK: - Game Result

enum GameResult: Equatable {
    case won(BoardPlayer, [Int])
    case draw
    case playing

    static func == (lhs: GameResult, rhs: GameResult) -> Bool {
        switch (lhs, rhs) {
        case (.playing, .playing): return true
        case (.draw, .draw): return true
        case (.won(let a, _), .won(let b, _)): return a == b
        default: return false
        }
    }
}

// MARK: - App Screen

enum AppScreen: Equatable {
    case welcome
    case setupPlayer(Int)
    case chooseXO
    case game
    case result
    case stats(PlayerProfile)
}

// MARK: - Sound Effect

enum SoundEffect: CaseIterable {
    case tap, win, draw, lose

    // Base frequency in Hz
    var frequency: Float {
        switch self {
        case .tap:  return 880   // A5  – bright click
        case .win:  return 660   // E5  – triumphant
        case .draw: return 440   // A4  – neutral
        case .lose: return 275   // C#4 – low, somber
        }
    }

    // Second partial for richness (0 = none)
    var harmonic: Float {
        switch self {
        case .win:  return 990   // B5 – major-6th interval above E5
        case .draw: return 550   // C#5 – slight dissonance for "meh"
        default:    return 0
        }
    }

    // Duration in seconds
    var duration: Double {
        switch self {
        case .tap:  return 0.07
        case .win:  return 0.55
        case .draw: return 0.40
        case .lose: return 0.40
        }
    }

    // Peak amplitude (0–1)
    var volume: Float {
        switch self {
        case .tap:  return 0.38
        case .win:  return 0.60
        case .draw: return 0.48
        case .lose: return 0.48
        }
    }
}
