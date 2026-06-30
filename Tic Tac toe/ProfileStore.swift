import SwiftUI
import Combine
import AVFoundation

class ProfileStore: ObservableObject {
    @Published var profiles: [PlayerProfile] = []

    private let key = "ttt_profiles"

    init() { load() }

    func load() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([PlayerProfile].self, from: data) {
            profiles = decoded
        }
    }

    func save() {
        if let encoded = try? JSONEncoder().encode(profiles) {
            UserDefaults.standard.set(encoded, forKey: key)
        }
    }

    func add(_ profile: PlayerProfile) {
        profiles.append(profile)
        save()
    }

    func update(_ profile: PlayerProfile) {
        if let idx = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[idx] = profile
            save()
        }
    }

    func delete(_ profile: PlayerProfile) {
        profiles.removeAll { $0.id == profile.id }
        save()
    }

    func recordResult(winner: PlayerProfile?, loser: PlayerProfile?, isDraw: Bool,
                      p1: PlayerProfile, p2: PlayerProfile) {
        var a = p1; var b = p2
        if isDraw {
            a.draws += 1; b.draws += 1
        } else if let w = winner, let l = loser {
            if w.id == a.id { a.wins += 1 } else { b.wins += 1 }
            if l.id == a.id { a.losses += 1 } else { b.losses += 1 }
        }
        update(a); update(b)
    }
}
