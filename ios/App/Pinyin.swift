import SwiftUI

/// Pinyin drawn a syllable at a time in its tone's colour, as the terminal
/// game does (internal/ui/tones.go), so tones are seen every time a word is.
enum Pinyin {
    /// Neutral, then tones 1 to 4.
    static let colours: [Color] = [
        Color(red: 0.60, green: 0.63, blue: 0.65),
        Color(red: 0.88, green: 0.42, blue: 0.35),
        Color(red: 0.90, green: 0.66, blue: 0.29),
        Color(red: 0.44, green: 0.75, blue: 0.45),
        Color(red: 0.42, green: 0.63, blue: 0.88),
    ]

    /// The same five, dark enough to read on `Theme.mist`.
    static let deepColours: [Color] = [
        Color(red: 0.36, green: 0.41, blue: 0.44),
        Color(red: 0.75, green: 0.23, blue: 0.17),
        Color(red: 0.58, green: 0.36, blue: 0.02),
        Color(red: 0.13, green: 0.46, blue: 0.20),
        Color(red: 0.13, green: 0.38, blue: 0.70),
    ]

    private static let marks: [Character: Int] = {
        var out: [Character: Int] = [:]
        for (i, vowels) in ["āēīōūǖĀĒĪŌŪǕ", "áéíóúǘÁÉÍÓÚǗ", "ǎěǐǒǔǚǍĚǏǑǓǙ", "àèìòùǜÀÈÌÒÙǛ"].enumerated() {
            for v in vowels { out[v] = i + 1 }
        }
        return out
    }()

    /// The tone of a syllable from its mark; 0 when it has none.
    static func tone(of syllable: Substring) -> Int {
        syllable.lazy.compactMap { marks[$0] }.first ?? 0
    }

    /// The pinyin as text, each syllable in its tone's colour (or plain,
    /// when the learner turns tone colours off). `onMist` is for the pale
    /// panels under the paintings.
    @MainActor static func coloured(_ pinyin: String, onMist: Bool = false) -> Text {
        let tones = onMist ? deepColours : colours
        let plain = onMist ? Theme.soft : Theme.slate
        var text = Text("")
        for (i, word) in pinyin.split(separator: " ", omittingEmptySubsequences: false).enumerated() {
            if i > 0 { text = text + Text(" ") }
            text = text + Text(String(word)).foregroundStyle(SoundSettings.toneColours ? tones[tone(of: word)] : plain)
        }
        return text
    }
}
