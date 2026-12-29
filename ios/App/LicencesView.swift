import SwiftUI

/// The licences of what the app is built with. scripts/ios-licences.py
/// writes the file it shows.
struct LicencesView: View {
    /// One licence a row, so that a long text is laid out as it scrolls in.
    static let texts: [String] = {
        guard let file = Bundle.main.url(forResource: "Licences", withExtension: "txt"),
              let text = try? String(contentsOf: file, encoding: .utf8) else { return [] }
        return text.components(separatedBy: "\n\n" + String(repeating: "-", count: 60) + "\n\n")
    }()

    var body: some View {
        List(Array(Self.texts.enumerated()), id: \.offset) { _, text in
            Text(text).font(.footnote).textSelection(.enabled)
        }
        .listStyle(.plain)
        .navigationTitle("Licences")
        .navigationBarTitleDisplayMode(.inline)
    }
}
