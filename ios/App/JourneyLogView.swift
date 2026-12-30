import SwiftUI
import TuiLaoShiCore

/// The journey log, as the engine's JourneyLog() reports it (mobile/journeylog.go).
struct JourneyLog: Decodable, Sendable {
    struct Demon: Decodable, Hashable, Identifiable, Sendable {
        let name: String
        let pinyin: String
        let english: String
        let title: String
        let titlePinyin: String
        let titleEnglish: String
        let origin: String
        let powers: String
        let weakness: String
        let chapter: String
        let portrait: String
        let defeated: Bool
        var id: String { name }
    }
    struct Passage: Decodable, Sendable {
        let tribulation: Int
        let unlocked: Bool
        // The rest only once unlocked.
        let title: String?
        let chinese: String?
        let passage: [Reading.Token]?
        let english: String?
    }
    let demons: [Demon]
    let defeated: Int
    let lore: [Passage]
    let unlocked: Int
}

extension Engine {
    func journeyLog() async throws -> JourneyLog { try await decode(JourneyLog.self) { h, e in h.core.journeyLog(e) } }
}

/// 西游记 The journey log, as the Mac's journey screen keeps it: the
/// bestiary of the pilgrimage's demons, each marked once vanquished, and the
/// story passages unlocked by the tribulations reached.
struct JourneyLogView: View {
    private enum Half: Hashable { case bestiary, lore }

    @Environment(Engine.self) private var engine
    @State private var log: JourneyLog?
    @State private var half = Half.bestiary
    @State private var failed: String?

    var body: some View {
        List {
            if let log {
                Section {
                    Picker("Log", selection: $half) {
                        Text("妖怪 Bestiary").tag(Half.bestiary)
                        Text("故事 Stories").tag(Half.lore)
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("log.half")
                    Text(half == .bestiary ? "\(log.defeated) of \(log.demons.count) demons vanquished"
                                           : "\(log.unlocked) of \(log.lore.count) passages unlocked")
                        .font(.footnote).foregroundStyle(Theme.soft)
                        .accessibilityIdentifier("log.count")
                }
                switch half {
                case .bestiary:
                    Section {
                        ForEach(log.demons) { d in
                            NavigationLink(value: d) { row(d) }.accessibilityIdentifier("log.demon.\(d.name)")
                        }
                    }
                case .lore:
                    ForEach(log.lore, id: \.tribulation) { p in Section { passage(p) } }
                }
            } else if let failed {
                LoadFailed(what: "The journey log", message: failed) { await load() }
            } else {
                ProgressView()
            }
        }
        .navigationTitle("西游记 Journey log")
        .townPage(nil)
        .navigationDestination(for: JourneyLog.Demon.self) { DemonView(demon: $0) }
        .task { await load() }
    }

    private func load() async {
        do {
            log = try await engine.journeyLog()
            failed = nil
        } catch {
            failed = error.localizedDescription
        }
    }

    private func row(_ d: JourneyLog.Demon) -> some View {
        HStack(spacing: 12) {
            if let img = UIImage(named: d.portrait) {
                Image(uiImage: img).resizable().scaledToFill()
                    .frame(width: 56, height: 56).clipShape(.rect(cornerRadius: 8))
                    .saturation(d.defeated ? 1 : 0.15)
                    .accessibilityHidden(true)
            }
            DemonName(chinese: d.name, pinyin: d.pinyin, english: d.english, size: 20)
            Spacer(minLength: 8)
            if d.defeated {
                Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.deepJade).accessibilityLabel("Vanquished")
            }
        }
    }

    @ViewBuilder private func passage(_ p: JourneyLog.Passage) -> some View {
        if p.unlocked, let tokens = p.passage {
            let text = tokens.map(\.text).joined()
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(p.chinese ?? "").font(Theme.heading(22)).accessibilityAddTraits(.isHeader)
                    Text(p.title ?? "").font(.subheadline.weight(.semibold))
                    Text("Tribulation \(p.tribulation)").font(.caption).foregroundStyle(Theme.soft)
                }
                Spacer(minLength: 8)
                Button { Speaker.chinese(text) } label: { Image(systemName: "speaker.wave.2") }
                    .buttonStyle(.borderless).accessibilityLabel("Read the passage aloud")
            }
            ChineseText(text: text, size: 20, glossed: tokens).accessibilityIdentifier("log.passage.\(p.tribulation)")
            Text(p.english ?? "").font(.callout).foregroundStyle(Theme.soft)
        } else {
            Label("Reach tribulation \(p.tribulation) to unlock", systemImage: "lock").font(.subheadline).foregroundStyle(Theme.soft)
        }
    }
}

/// A demon's name or title, its pinyin over it and its English under it.
private struct DemonName: View {
    let chinese: String
    let pinyin: String
    let english: String
    let size: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Pinyin.coloured(pinyin, onMist: true).font(.caption)
            Text(chinese).font(Theme.heading(size))
            Text(english).font(.caption).foregroundStyle(Theme.soft)
        }
    }
}

/// One demon of the bestiary: its portrait, title, origin, powers, and how
/// it was beaten.
struct DemonView: View {
    let demon: JourneyLog.Demon

    var body: some View {
        List {
            Section {
                if let img = UIImage(named: demon.portrait) {
                    Image(uiImage: img).resizable().scaledToFit()
                        .saturation(demon.defeated ? 1 : 0.3)
                        .listRowInsets(EdgeInsets())
                        .accessibilityLabel("Portrait of \(demon.english)")
                        .accessibilityIdentifier("demon.portrait")
                }
                DemonName(chinese: demon.name, pinyin: demon.pinyin, english: demon.english, size: 30)
                if demon.title != demon.name {
                    DemonName(chinese: demon.title, pinyin: demon.titlePinyin, english: demon.titleEnglish, size: 20)
                }
                Label(demon.defeated ? "Vanquished" : "Not yet beaten", systemImage: demon.defeated ? "checkmark.seal.fill" : "seal")
                    .font(.footnote.weight(.semibold)).foregroundStyle(demon.defeated ? Theme.deepJade : Theme.soft)
                    .accessibilityIdentifier("demon.standing")
            }
            Section("来历 Origin") { Text(demon.origin) }
            Section("神通 Powers") { Text(demon.powers) }
            Section("弱点 Weakness") { Text(demon.weakness) }
            Section("回目 In the novel") { Text(demon.chapter) }
        }
        .navigationTitle(demon.name)
        .townPage(nil)
    }
}
