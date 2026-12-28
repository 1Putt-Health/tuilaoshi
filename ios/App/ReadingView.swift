import AVFoundation
import SwiftUI

/// Something to read, as the Go engine's Readings() lists it.
struct ReadingItem: Decodable, Identifiable, Hashable {
    let id: String
    let title: String
    let tag: String

    /// "在餐厅 At the Restaurant" as its Chinese and its English; a title
    /// in one language is all heading.
    var titleParts: (heading: String, english: String?) {
        guard let at = title.firstIndex(where: { $0.isASCII && $0.isLetter }), at > title.startIndex,
              title[title.index(before: at)] == " " else { return (title, nil) }
        return (title[..<at].trimmingCharacters(in: .whitespaces), String(title[at...]))
    }
}

/// An opened reading: lines split into words, each word glossed.
struct Reading: Decodable {
    struct Token: Decodable, Hashable {
        let text: String
        let word: Bool
        let pinyin: String?
        let english: String?
        let inDeck: Bool?
    }

    struct Line: Decodable {
        let speaker: String?
        let tokens: [Token]
        let english: String?
        let pinyin: String?
        let startMs: Int?
        let endMs: Int?

        var text: String { tokens.map(\.text).joined() }
    }

    let title: String
    let audio: String?
    let lines: [Line]
}

/// Plays a stretch of a text's recording: the line a learner is reading.
@MainActor final class ClipPlayer {
    private var player: AVAudioPlayer?
    private var stop: Task<Void, Never>?

    func play(_ path: String, from start: Int, to end: Int) {
        stop?.cancel()
        player?.stop()
        guard let p = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: path)) else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        p.currentTime = Double(start) / 1000
        p.play()
        player = p
        stop = Task { [weak p] in
            try? await Task.sleep(for: .milliseconds(end - start))
            if !Task.isCancelled { p?.stop() }
        }
    }
}

/// The readings and journey episodes reached so far, then the teahouse
/// storyteller.
struct ReadingListView: View {
    @Environment(Engine.self) private var engine
    @State private var items: [ReadingItem] = []
    @State private var error: String?

    var body: some View {
        GeometryReader { geo in
            ZStack {
                PilgrimBackdrop(share: 0.4)
                list
                    .scrollContentBackground(.hidden)
                    .contentMargins(.top, geo.size.height * 0.2, for: .scrollContent)
                    .fadesBelowBar()
            }
        }
        .foregroundStyle(Theme.ink)
        .overlay {
            if let error { ContentUnavailableView("Nothing to read", systemImage: "book", description: Text(error)) }
        }
        .navigationTitle("读 Read")
        .paintedBar()
        .navigationDestination(for: ReadingItem.self) { ReaderView(item: $0) }
        .task {
            do { items = try await engine.readings() } catch { self.error = error.localizedDescription }
        }
    }

    private var list: some View {
        List {
            ForEach(items) { item in
                NavigationLink(value: item) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title).font(.headline)
                        Text(item.tag).font(.caption).foregroundStyle(Theme.soft)
                    }
                }
            }
            Section {
                NavigationLink { StorytellerView() } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("说书人 The Storyteller").font(.headline)
                        Text("Journey to the West retold in words you know, a chapter a day").font(.caption).foregroundStyle(Theme.soft)
                    }
                }
                .accessibilityIdentifier("read.storyteller")
            }
        }
    }
}

/// A text to read word by word: tap a word for its gloss, mark it unknown,
/// or keep it with its sentence as a card.
struct ReaderView: View {
    let item: ReadingItem
    var intro: String? // told in English before the text
    @Environment(Engine.self) private var engine
    @State private var reading: Reading?
    @State private var selected: (line: Int, token: Reading.Token)?
    @ScaledMetric(relativeTo: .title2) private var wordSize: CGFloat = 24
    @ScaledMetric(relativeTo: .subheadline) private var speakerWidth: CGFloat = 52
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showEnglish = false
    @State private var showPinyin = false
    @State private var clips = ClipPlayer()
    @State private var marked: Set<String> = []
    @State private var status = ""
    @State private var error: String?

    var body: some View {
        // Measured around the gloss too, so the text holds still as it opens.
        GeometryReader { geo in
            ZStack {
                PilgrimBackdrop(share: 0.4)
                page(gap: typeSize.isAccessibilitySize ? 16 : geo.size.height * 0.2)
            }
        }
        .foregroundStyle(Theme.ink)
        .navigationTitle(item.title)
        .paintedBar()
        .toolbar {
            // The title is the page's heading; the bar has no room for it.
            ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1).accessibilityHidden(true) }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Toggle("Pinyin", isOn: $showPinyin).toggleStyle(.button).tint(Theme.deepJade)
                Toggle("English", isOn: $showEnglish).toggleStyle(.button).tint(Theme.deepJade)
            }
        }
        .task {
            do { reading = try await engine.reading(item.id) } catch { self.error = error.localizedDescription }
        }
    }

    /// The text on its mist, `gap` below the bar, and under it the gloss.
    private func page(gap: CGFloat) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    heading
                    if let intro { Text(intro).font(.callout).foregroundStyle(Theme.soft) }
                    if let reading {
                        ForEach(reading.lines.indices, id: \.self) { i in line(i, reading.lines[i]) }
                    } else if let error {
                        Text(error).foregroundStyle(Theme.deepCinnabar)
                    } else {
                        ProgressView()
                    }
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background {
                    VStack(spacing: 0) {
                        Theme.fade.frame(height: 48)
                        Theme.mist
                    }
                    .padding(.top, -48)
                }
                .padding(.top, gap)
            }
            .fadesBelowBar()
            if let selected, let reading { gloss(selected.token, in: reading.lines[selected.line]) }
            if item.id.hasPrefix("story:"), reading != nil, selected == nil {
                // The storyteller's questions, after reading, by the Mac's rules.
                NavigationLink { HearingView(item: item, listenFirst: false) } label: {
                    Label("Questions on this chapter", systemImage: "questionmark.bubble")
                }
                .buttonStyle(WideButton())
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
                .background(Theme.mist)
                .accessibilityIdentifier("story.questions")
            }
        }
    }

    private var heading: some View {
        let title = item.titleParts
        return VStack(alignment: .leading, spacing: 2) {
            Text(title.heading).font(Theme.heading(36))
            if let english = title.english {
                Text(english).font(.subheadline)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1) // Songti grows less, and leads
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    /// A line beside its speaker, or under them at accessibility text sizes.
    @ViewBuilder
    private func line(_ i: Int, _ line: Reading.Line) -> some View {
        if let speaker = line.speaker, !speaker.isEmpty {
            let name = Text(speaker).font(.subheadline).foregroundStyle(Theme.soft)
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) { name; words(i, line) }
            } else {
                HStack(alignment: .top, spacing: 12) {
                    name.frame(width: speakerWidth, alignment: .leading)
                        .padding(.top, wordSize * (showPinyin ? 0.9 : 0.25)) // level with the words
                    words(i, line)
                }
            }
        } else {
            words(i, line)
        }
    }

    private func words(_ i: Int, _ line: Reading.Line) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            let pieces = Punctuation.split(line.tokens)
            FlowLayout(spacing: 0, lineSpacing: 6) {
                ForEach(Array(pieces.enumerated()), id: \.offset) { n, tok in
                    let chosen = isChosen(i, tok)
                    VStack(spacing: 0) {
                        if showPinyin {
                            // Pinyin over each word in its tones' colours; a blank over punctuation keeps the row even.
                            if tok.word, let p = tok.pinyin { (chosen ? Text(p) : Pinyin.coloured(p, onMist: true)).font(.caption) } else { Text(" ").font(.caption) }
                        }
                        Text(tok.text).font(.system(size: wordSize))
                    }
                    .padding(.horizontal, showPinyin && tok.word ? 3 : 0) // or one word's pinyin runs into the next
                    .background(chosen ? Theme.deepJade : .clear, in: .rect(cornerRadius: 5))
                    .foregroundStyle(chosen ? .white : marked.contains(tok.text) ? Theme.deepCinnabar : Theme.ink)
                    .onTapGesture { if tok.word { selected = (i, tok); status = "" } }
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(tok.word ? .isButton : [])
                    .accessibilityIdentifier(tok.word ? "word" : "")
                    .layoutValue(key: StaysWithPrevious.self, value: n > 0 && Punctuation.joins(pieces[n - 1].text, tok.text))
                }
            }
            if showEnglish, let en = line.english { Text(en).font(.callout).foregroundStyle(Theme.soft) }
        }
    }

    private func isChosen(_ line: Int, _ tok: Reading.Token) -> Bool {
        selected.map { $0.line == line && $0.token == tok } ?? false
    }

    /// The word's meaning, in pale ink on a dark panel over the page's foot.
    private func gloss(_ tok: Reading.Token, in line: Reading.Line) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(tok.text).font(Theme.heading(36))
                if let p = tok.pinyin { Pinyin.coloured(p).font(.title3.italic()) }
                Spacer()
                Button { hear(line) } label: { Image(systemName: "speaker.wave.2") }
                    .accessibilityLabel("Read the line aloud")
                NavigationLink(value: LookupQuery(text: tok.text)) { Text("More").fontWeight(.semibold).fixedSize() }
                    .accessibilityIdentifier("gloss.more")
            }
            Text(tok.english ?? "Not in your decks or this text's word list yet.")
                .foregroundStyle(Theme.mist.opacity(tok.english == nil ? 0.75 : 1))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { glossButtons(tok, line) }
                VStack(spacing: 8) { glossButtons(tok, line) }
            }
            if !status.isEmpty { Text(status).font(.footnote).foregroundStyle(Theme.mist.opacity(0.85)) }
        }
        .padding(.horizontal, 20).padding(.top, 16).padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(Theme.mist)
        .tint(Theme.mist)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24).fill(Theme.ink).ignoresSafeArea(edges: .bottom)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1) // larger, it covers the text it glosses
    }

    @ViewBuilder private func glossButtons(_ tok: Reading.Token, _ line: Reading.Line) -> some View {
        Button("I didn't know it") { Task { await mark(tok) } }
            .buttonStyle(InkButton(first: true))
            .disabled(tok.inDeck != true || marked.contains(tok.text))
        Button("Sentence card") { Task { await keep(tok, line) } }
            .buttonStyle(InkButton())
            .disabled(tok.english == nil)
    }

    /// The line from the text's own recording when it has one, else read aloud.
    private func hear(_ line: Reading.Line) {
        if let audio = reading?.audio, !audio.isEmpty, let start = line.startMs, let end = line.endMs, end > start {
            clips.play(audio, from: start, to: end)
        } else {
            Speaker.chinese(line.text)
        }
    }

    private func mark(_ tok: Reading.Token) async {
        do {
            if try await engine.markUnknown(tok.text) {
                marked.insert(tok.text)
                status = "\(tok.text) will come back for review tomorrow."
            }
        } catch { status = error.localizedDescription }
    }

    private func keep(_ tok: Reading.Token, _ line: Reading.Line) async {
        do {
            let added = try await engine.addSentenceCard(tok.text, pinyin: tok.pinyin ?? "", english: tok.english ?? "", line: line.text)
            status = added ? "\(tok.text) joins your reviews with this sentence." : "\(tok.text) already has a sentence card."
        } catch { status = error.localizedDescription }
    }
}

/// Where a line of Chinese may not break: before a closing mark, or after
/// an opening one.
enum Punctuation {
    private static let opening: Set<Character> = ["“", "‘", "《", "（", "「", "『", "【"]
    private static let closing: Set<Character> = ["。", "，", "、", "？", "！", "：", "；", "”", "’", "》", "）", "」", "』", "】", "…"]

    /// Marks that close and then open (：“) as two, so a row can break between them.
    static func split(_ tokens: [Reading.Token]) -> [Reading.Token] {
        tokens.flatMap { t -> [Reading.Token] in
            guard !t.word, let at = t.text.firstIndex(where: opening.contains), at > t.text.startIndex else { return [t] }
            return [t.text[..<at], t.text[at...]].map { .init(text: String($0), word: false, pinyin: nil, english: nil, inDeck: nil) }
        }
    }

    static func joins(_ before: String, _ after: String) -> Bool {
        before.last.map(opening.contains) == true || after.first.map(closing.contains) == true
    }
}

/// A child of FlowLayout that never starts a row the one before it isn't on.
struct StaysWithPrevious: LayoutValueKey { static let defaultValue = false }

/// Lays its children out in rows, wrapping like text.
struct FlowLayout: Layout {
    var spacing: CGFloat = 4
    var lineSpacing: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews)
        return CGSize(width: rows.map(\.width).max() ?? 0, height: rows.map(\.height).reduce(0, +) + lineSpacing * CGFloat(max(rows.count - 1, 0)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(width: bounds.width, subviews) {
            var x = bounds.minX
            for i in row.items {
                let size = subviews[i].sizeThatFits(.unspecified)
                subviews[i].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + lineSpacing
        }
    }

    private struct Row { var items: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(width: CGFloat, _ subviews: Subviews) -> [Row] {
        let width = width + 0.01 // widths summed in another order differ by a hair; a row laid out at its own width must not break
        var rows = [Row()]
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        var i = 0
        while i < sizes.count {
            var end = i + 1 // the children from i that stay together
            while end < sizes.count, subviews[end][StaysWithPrevious.self] { end += 1 }
            let together = sizes[i..<end].map(\.width).reduce(0, +) + spacing * CGFloat(end - i - 1)
            for j in i..<end {
                // A group wider than a row still breaks where it must.
                let needed = j == i && together <= width ? together : sizes[j].width
                if let last = rows.last, !last.items.isEmpty, last.width + spacing + needed > width { rows.append(Row()) }
                var row = rows[rows.count - 1]
                row.width += (row.items.isEmpty ? 0 : spacing) + sizes[j].width
                row.height = max(row.height, sizes[j].height)
                row.items.append(j)
                rows[rows.count - 1] = row
            }
            i = end
        }
        return rows
    }
}
