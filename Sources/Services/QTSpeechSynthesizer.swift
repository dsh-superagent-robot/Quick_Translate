// Architecture: EventDrivenState
// Layer: Application
import Foundation
import AVFoundation

@MainActor
final class QTSpeechSynthesizer: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    static let shared = QTSpeechSynthesizer()

    @Published private(set) var qtIsSpeaking = false
    @Published private(set) var qtSpeakingText = ""
    private let qtSynthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        qtSynthesizer.delegate = self
    }

    func qtSpeak(_ qtText: String, qtLanguageCode: String, qtSpeed: Double) {
        let qtTrimmed = qtText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !qtTrimmed.isEmpty else { return }
        if qtSynthesizer.isSpeaking {
            qtSynthesizer.stopSpeaking(at: .immediate)
        }
        let qtLocale = Locale(identifier: qtLanguageCode)
        let qtUtterance = AVSpeechUtterance(string: qtTrimmed)
        qtUtterance.voice = AVSpeechSynthesisVoice(language: qtLanguageCode)
            ?? AVSpeechSynthesisVoice(language: Locale.current.identifier)
        let qtRate = Float(max(0.1, min(0.9, 0.35 + qtSpeed * 0.45)))
        qtUtterance.rate = qtRate
        qtUtterance.pitchMultiplier = 1.0
        qtUtterance.volume = 1.0
        qtSpeakingText = qtTrimmed
        qtIsSpeaking = true
        qtSynthesizer.speak(qtUtterance)
        _ = qtLocale
    }

    func qtStop() {
        qtSynthesizer.stopSpeaking(at: .immediate)
        qtIsSpeaking = false
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.qtIsSpeaking = false
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.qtIsSpeaking = false
        }
    }
}
