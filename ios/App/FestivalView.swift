import SwiftUI
import TuiLaoShiCore

/// The festivals screen, as the engine's Festival() reports it (mobile/festival.go).
struct Festival: Decodable, Equatable, Sendable {
    struct Word: Decodable, Equatable, Hashable, Sendable {
        let chinese: String
        let pinyin: String
        let meaning: String
    }
    struct Question: Decodable, Equatable, Sendable {
        let text: String
        let state: String // open, done, or locked until tomorrow
    }
    struct Asking: Decodable, Equatable, Sendable {
        let question: String
        let choices: [String]
        let answered: Int? // the choice taken
        let right: Int?    // the right choice, told once answered
    }
    /// Empty when the calendar has no festival ahead.
    let name: String
    let english: String
    let date: String
    let days: Int
    let on: Bool
    let desc: String
    /// Its lines; the story and questions are there only while it is on.
    let story: [String]
    let storyEnglish: String?
    let words: [Word]
    let questions: [Question]
    let added: Int
    let questionPay: Int
    let festivalPay: Int
    let ingots: Int
    let claimed: Bool
    let asking: Asking?
    let note: String?
    let noteGood: Bool?
    /// The words of each line of Chinese here, by the pinyin written for it.
    let gloss: [String: [Reading.Token]]
}

extension Engine {
    /// The festival on now, or the next. While one is on its words join the reviews.
    func festival() async throws -> Festival { try await decode(Festival.self) { h, e in h.core.festival(e) } }
    func festivalAsk(_ n: Int) async throws -> Festival { try await decode(Festival.self) { h, e in h.core.festivalAsk(n, error: e) } }
    func festivalAnswer(_ i: Int) async throws -> Festival { try await decode(Festival.self) { h, e in h.core.festivalAnswer(i, error: e) } }
}

/// 节日 The Chinese festival on now, or the next with a countdown, by the
/// Mac's rules. While one is on its story is read, its words join the
/// reviews, and its two questions pay: a miss shuts one until tomorrow, and
/// both right pay a 元宝.
struct FestivalView: View {
    @Environment(Engine.self) private var engine
    @State private var festival: Festival?
    @State private var english = false
    @State private var failed: String?
    @State private var busy = false

    var body: some View {
        List {
            if let f = festival {
                if let failed { LoadNote(what: "The festival", message: failed) { await load { try await engine.festival() } } }
                if f.name.isEmpty {
                    Text("No festival dates ahead: the calendar needs extending.").foregroundStyle(Theme.soft)
                } else if let a = f.asking {
                    question(a, f)
                    story(f)
                } else {
                    heading(f)
                    if f.on {
                        story(f)
                        questions(f)
                    }
                    words(f)
                }
            } else if let failed {
                LoadFailed(what: "The festival", message: failed) { await load { try await engine.festival() } }
            } else {
                ProgressView()
            }
        }
        .id(festival?.asking?.question) // a question opens at its top
        .navigationTitle("节日 Festivals")
        .townPage(nil)
        .task { await load { try await engine.festival() } }
        .onDisappear { Task { await engine.refresh() } } // the purse and the cards due
    }

    private func heading(_ f: Festival) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                line(f.on ? "\(f.name)快乐！" : f.name, 34, f).accessibilityIdentifier("festival.name")
                Text(f.english).font(.headline)
                Text(f.on ? "Today" : "\(f.date) · in \(f.days) day\(f.days == 1 ? "" : "s")")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(f.on ? Theme.deepCinnabar : Theme.deepOchre)
                    .accessibilityIdentifier("festival.when")
            }
            Text(f.desc).font(.callout)
            if !f.on {
                Text("When it comes, its story, two questions and a 元宝 will be here, and its words join your reviews.")
                    .font(.footnote).foregroundStyle(Theme.soft)
            } else if f.added > 0 {
                Text("\(f.added) festival word\(f.added == 1 ? "" : "s") joined your reviews.").font(.footnote).foregroundStyle(Theme.deepJade)
            }
        }
    }

    private func story(_ f: Festival) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(f.story, id: \.self) { line($0, 20, f) }
            }
            Toggle("English", isOn: $english).font(.subheadline).accessibilityIdentifier("festival.english")
            if english, let e = f.storyEnglish { Text(e).font(.callout).foregroundStyle(Theme.soft) }
        } header: {
            HStack {
                Text("故事 The story")
                Spacer()
                Button { Speaker.chinese(f.story.joined()) } label: { Image(systemName: "speaker.wave.2") }
                    .accessibilityLabel("Read the story aloud")
            }
        }
    }

    private func questions(_ f: Festival) -> some View {
        Section {
            ForEach(Array(f.questions.enumerated()), id: \.offset) { i, q in
                Button { Task { await load { try await engine.festivalAsk(i) } } } label: {
                    row(q.text, f) {
                        switch q.state {
                        case "done": Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.deepJade).accessibilityLabel("Answered")
                        case "locked": Text("tomorrow").font(.caption.weight(.semibold)).foregroundStyle(Theme.deepOchre)
                        default: Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(Theme.soft).accessibilityHidden(true)
                        }
                    }
                }
                .buttonStyle(RowButton())
                .disabled(busy || q.state != "open")
                .accessibilityIdentifier("festival.question.\(i)")
            }
            if f.claimed, f.note == nil {
                Label("The festival's reward is yours.", systemImage: "seal.fill").font(.footnote).foregroundStyle(Theme.deepJade)
            }
            note(f)
        } header: {
            Text("问题 Questions")
        } footer: {
            Text("\(f.questionPay) 铜钱 each; both: +\(f.festivalPay) 铜钱 +\(f.ingots) 元宝")
        }
    }

    private func question(_ a: Festival.Asking, _ f: Festival) -> some View {
        Section {
            line(a.question, 24, f).accessibilityIdentifier("festival.asked")
            ForEach(Array(a.choices.enumerated()), id: \.offset) { i, c in
                Button { Task { await load { try await engine.festivalAnswer(i) } } } label: {
                    row(c, f) {
                        if i == a.right {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.deepJade).accessibilityLabel("The right answer")
                        } else if i == a.answered {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.deepCinnabar).accessibilityLabel("Your answer")
                        }
                    }
                }
                .buttonStyle(RowButton())
                .disabled(busy || a.answered != nil)
                .accessibilityIdentifier("festival.choice.\(i)")
            }
            if let taken = a.answered {
                Text(taken == a.right ? "Right! +\(f.questionPay) 铜钱" : "Not quite. Read it again and try tomorrow.")
                    .font(.callout.weight(.semibold)).foregroundStyle(taken == a.right ? Theme.deepJade : Theme.deepOchre)
                    .accessibilityIdentifier("festival.verdict")
            }
            note(f)
            Button("Back to the festival") { Task { await load { try await engine.festival() } } }
                .disabled(busy)
                .accessibilityIdentifier("festival.back")
        }
    }

    private func line(_ chinese: String, _ size: CGFloat, _ f: Festival) -> ChineseText {
        ChineseText(text: chinese, size: size, glossed: f.gloss[chinese])
    }

    /// A line of Chinese that can be tapped as a whole: its words don't take
    /// the tap for their glosses.
    private func row(_ chinese: String, _ f: Festival, @ViewBuilder end: () -> some View) -> some View {
        HStack {
            line(chinese, 20, f).allowsHitTesting(false)
            Spacer(minLength: 8)
            end()
        }
        .frame(minHeight: 44)
        .contentShape(.rect)
    }

    private func words(_ f: Festival) -> some View {
        Section("词语 Its words") {
            ForEach(f.words, id: \.self) { w in
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(w.chinese).font(.title3)
                        Pinyin.coloured(w.pinyin, onMist: true).font(.subheadline)
                    }
                    Text(w.meaning).font(.footnote).foregroundStyle(Theme.soft)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    @ViewBuilder private func note(_ f: Festival) -> some View {
        if let n = f.note {
            Text(n).font(.callout).foregroundStyle(f.noteGood == true ? Theme.deepJade : Theme.deepOchre)
                .accessibilityIdentifier("festival.note")
        }
    }

    private func load(_ get: () async throws -> Festival) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            let next = try await get()
            if let a = next.asking, let taken = a.answered { (taken == a.right ? Cue.coins : Cue.wrong).play() }
            festival = next
            failed = nil
        } catch {
            failed = error.localizedDescription
        }
    }
}
