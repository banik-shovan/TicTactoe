import AVFoundation

// MARK: - Sound Manager
// Uses AVAudioEngine with a static graph (one permanent AVAudioPlayerNode per effect).
// The graph must be fully connected BEFORE engine.start() is called; otherwise AVAudio
// throws 'inputNode != nullptr || outputNode != nullptr'. Engine is started lazily on
// first play() so the audio session can be activated first.

final class SoundManager {
    static let shared = SoundManager()

    private let engine     = AVAudioEngine()
    private var players:   [SoundEffect: AVAudioPlayerNode] = [:]
    private var buffers:   [SoundEffect: AVAudioPCMBuffer]  = [:]
    private let sampleRate: Double = 44_100

    private init() {
        buildGraph()   // attach + connect nodes → implicitly creates outputNode
        // engine is NOT started here; started lazily in play()
    }

    // MARK: – Static graph
    // One permanent node per effect; reusing nodes avoids attach/detach overhead
    // and keeps the graph stable so the engine can be safely started.

    private func buildGraph() {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate,
                                         channels: 1) else { return }
        for effect in SoundEffect.allCases {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            players[effect] = node
            buffers[effect] = makeBuffer(for: effect, format: format)
        }
    }

    // MARK: – Lazy start

    private func ensureRunning() {
        guard !engine.isRunning else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(
                .ambient, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()
        } catch {
            print("SoundManager: engine start failed – \(error)")
        }
    }

    // MARK: – PCM buffer synthesis

    private func makeBuffer(for effect: SoundEffect,
                            format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(sampleRate * effect.duration)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format,
                                          frameCapacity: frameCount) else { return nil }
        buf.frameLength = frameCount

        let data = buf.floatChannelData![0]
        let n    = Int(frameCount)
        let sr   = Float(sampleRate)

        for i in 0..<n {
            let t      = Float(i) / sr
            let env    = envelope(i, total: n)
            var sample = sin(2 * .pi * effect.frequency * t)
            if effect.harmonic > 0 {
                sample = sample * 0.7 + sin(2 * .pi * effect.harmonic * t) * 0.3
            }
            data[i] = sample * env * effect.volume
        }
        return buf
    }

    // Smooth attack → sustain → release envelope
    private func envelope(_ frame: Int, total: Int) -> Float {
        let t          = Float(frame) / Float(total)
        let attackEnd: Float = 0.03
        let decayEnd:  Float = 0.08
        let relStart:  Float = 0.70

        if t < attackEnd  { return t / attackEnd }
        if t < decayEnd   {
            let p = (t - attackEnd) / (decayEnd - attackEnd)
            return 1.0 - p * 0.15          // 1.0 → 0.85
        }
        if t >= relStart  {
            return 0.85 * max(0, (1 - t) / (1 - relStart))   // 0.85 → 0
        }
        return 0.85
    }

    // MARK: – Playback

    func play(_ effect: SoundEffect) {
        guard let node   = players[effect],
              let buffer = buffers[effect] else { return }
        ensureRunning()
        guard engine.isRunning else { return }

        // .interrupts replaces any currently-playing buffer on this node immediately
        node.scheduleBuffer(buffer, at: nil, options: .interrupts)
        node.play()   // no-op if the node is already playing; starts it if not
    }
}
