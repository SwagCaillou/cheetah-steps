import AVFoundation

/// Plays the soft "paw boop" when an activity is added.
/// Uses the ambient audio category, so it stays quiet when the phone is on silent
/// and never interrupts the user's music.
final class SoundPlayer {
    static let shared = SoundPlayer()
    private var boop: AVAudioPlayer?

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        if let url = Bundle.main.url(forResource: "pip-boop", withExtension: "wav") {
            boop = try? AVAudioPlayer(contentsOf: url)
            boop?.volume = 0.8
            boop?.prepareToPlay()
        }
    }

    func playBoop() {
        guard UserDefaults.standard.object(forKey: Keys.soundsOn) as? Bool ?? true else { return }
        try? AVAudioSession.sharedInstance().setActive(true, options: [])
        boop?.currentTime = 0
        boop?.play()
    }
}
