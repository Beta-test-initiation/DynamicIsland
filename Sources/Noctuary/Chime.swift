import AVFoundation

// A soft, low two-note bell (G4 → D5) with a long decay — grave, not bright.
// Mood-matched per the design-engineering principle: match motion (and sound) to the mood.
enum Chime {
    private static let engine = AVAudioEngine()
    private static let player = AVAudioPlayerNode()
    private static var started = false

    static func play() {
        let sr = 44_100.0
        let dur = 2.3
        let frames = AVAudioFrameCount(sr * dur)
        guard let fmt = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1),
              let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: frames),
              let data = buf.floatChannelData else { return }
        buf.frameLength = frames
        let ch = data[0]

        // (frequency, onset seconds)
        let notes: [(Double, Double)] = [(392.00, 0.0), (587.33, 0.20)]
        for n in 0..<Int(frames) {
            let t = Double(n) / sr
            var s = 0.0
            for (f, onset) in notes where t >= onset {
                let lt = t - onset
                let env = exp(-lt * 2.1)                       // gentle exponential decay
                s += sin(2 * .pi * f * lt) * env
                s += sin(2 * .pi * f * 2 * lt) * env * 0.18    // a touch of overtone
            }
            ch[n] = Float(s * 0.16)
        }

        if !started {
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: fmt)
            do { try engine.start() } catch { return }
            started = true
        }
        player.scheduleBuffer(buf, at: nil, options: [], completionHandler: nil)
        if !player.isPlaying { player.play() }
    }
}
