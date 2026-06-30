import UIKit

/// Thin wrapper around UIImpactFeedbackGenerator so call sites stay clean.
/// Haptics are skipped in previews and on devices without a haptic engine
/// (UIKit handles the latter silently).
@MainActor
final class HapticsManager {
    static let shared = HapticsManager()

    private let lightGen = UIImpactFeedbackGenerator(style: .light)
    private let mediumGen = UIImpactFeedbackGenerator(style: .medium)
    private let heavyGen = UIImpactFeedbackGenerator(style: .heavy)
    private let rigidGen = UIImpactFeedbackGenerator(style: .rigid)

    private init() {
        lightGen.prepare(); mediumGen.prepare()
        heavyGen.prepare(); rigidGen.prepare()
    }

    // Generators deactivate between uses on some devices, so each call
    // re-primes the engine before firing to keep feedback reliable.
    func light()  { lightGen.prepare();  lightGen.impactOccurred() }
    func medium() { mediumGen.prepare(); mediumGen.impactOccurred() }
    func heavy()  { heavyGen.prepare();  heavyGen.impactOccurred() }
    func rigid()  { rigidGen.prepare();  rigidGen.impactOccurred() }

    /// Short rolling pattern — a heavy hit followed quickly by a medium
    /// tap, so "roll" feels punchier than a single thud.
    func rollStart() {
        heavyGen.prepare()
        heavyGen.impactOccurred()
        Task {
            try? await Task.sleep(nanoseconds: 70_000_000)
            await MainActor.run {
                mediumGen.prepare()
                mediumGen.impactOccurred(intensity: 0.8)
            }
        }
    }
}
