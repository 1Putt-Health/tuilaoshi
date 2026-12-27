import SwiftUI

/// A session: one card at a time. Swipe right for good, left for again,
/// or use the buttons, which add hard and easy.
struct SessionView: View {
    @State var session: StudySession
    @Environment(Account.self) private var account
    @State private var drag = CGSize.zero
    @FocusState private var typing: Bool
    @State private var shadowing: Card?
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(Engine.self) private var engine
    /// Where the pilgrim stands: the region painted behind the cards.
    @State private var region: String?

    var body: some View {
        ZStack {
            PaintedBackdrop(region: region)
            if session.loading {
                ProgressView("Finding due cards…")
            } else if let error = session.error {
                ContentUnavailableView("Something went wrong", systemImage: "exclamationmark.triangle", description: Text(error))
            } else {
                VStack(spacing: 0) {
                    if session.card != nil { progress }
                    // Scrolls at large text sizes, with the controls kept
                    // below it: Hard and Easy have no swipe (#893).
                    GeometryReader { geo in
                        // The painting's share; a set one, so the word stays
                        // where it is when the answer shows. A typed card
                        // needs the room, for the keyboard and then the answer.
                        let gap = typing || typedAnswer || typeSize.isAccessibilitySize ? 16 : geo.size.height * 0.36
                        ScrollView {
                            panel
                                .frame(minHeight: max(0, geo.size.height - gap), alignment: .top)
                                .background {
                                    VStack(spacing: 0) {
                                        Theme.fade.frame(height: 48)
                                        Theme.mist
                                    }
                                    .padding(.top, -48)
                                }
                                .padding(.top, gap)
                        }
                        .scrollBounceBehavior(.basedOnSize)
                    }
                    if let card = session.card {
                        VStack(spacing: 8) {
                            if let note = session.saveNote {
                                Text(note).font(.footnote).foregroundStyle(Theme.deepCinnabar).multilineTextAlignment(.center)
                            }
                            controls(card)
                        }
                        .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
                        .background(Theme.mist)
                    }
                }
            }
        }
        .foregroundStyle(Theme.ink)
        .environment(\.colorScheme, .light) // the mist and the paintings are light
        .navigationTitle(session.mode.title)
        .navigationBarTitleDisplayMode(.inline)
        // A pale bar, not a hidden one: iOS keeps to the light scheme, and so
        // to dark words, only on a bar that shows. It fades, or its edge
        // would cut a dark painting.
        .toolbarBackground(
            LinearGradient(stops: [.init(color: Theme.mist.opacity(0.8), location: 0.65), .init(color: Theme.mist.opacity(0), location: 1)],
                           startPoint: .top, endPoint: .bottom),
            for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
        .sensoryFeedback(.selection, trigger: session.index)
        .task { await session.load() }
        .task {
            let here = try? await engine.road().region.id // none: the mist alone
            withAnimation(.easeOut(duration: 0.4)) { region = here }
        }
        .sheet(item: $shadowing) { card in
            ShadowView(line: card.sentence ?? card.chinese, pinyin: card.sentence == nil ? card.pinyin : "")
        }
        .onDisappear { Task { await session.finish() } }
    }

    /// A typed card with its answer showing.
    private var typedAnswer: Bool {
        guard session.revealed, let card = session.card else { return false }
        return session.mode.asking(card) == .production
    }

    /// The card, or the session's end, on mist that fades into the painting.
    private var panel: some View {
        Group {
            if let card = session.card {
                VStack(spacing: 16) {
                    face(card)
                        .offset(x: drag.width)
                        .rotationEffect(.degrees(drag.width / 25))
                        .gesture(swipe)
                    if session.revealed {
                        Text("Or swipe: right for good, left for again").font(.caption).foregroundStyle(Theme.soft)
                    }
                }
            } else {
                summary
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 8)
        .frame(maxWidth: .infinity)
    }

    private var progress: some View {
        ProgressView(value: Double(session.index), total: Double(max(session.cards.count, 1))) {
            Text("\(session.index + 1) of \(session.cards.count)").font(.subheadline.weight(.semibold))
        }
        .tint(Theme.deepJade)
        .padding(.horizontal, 14).padding(.vertical, 8)
        .background(Theme.mist.opacity(0.94), in: .rect(cornerRadius: 14))
        .dynamicTypeSize(...DynamicTypeSize.accessibility1) // it lies over the painting
        .padding(.horizontal, 20).padding(.vertical, 8)
    }

    @ViewBuilder
    private func face(_ card: Card) -> some View {
        VStack(spacing: 12) {
            switch session.mode.asking(card) {
            case .review, .recognition, .random:
                if card.new == true && !session.revealed {
                    Text("New word").font(.caption.bold()).foregroundStyle(Theme.deepJade).accessibilityIdentifier("card.new")
                }
                word(card.chinese, size: 80)
                if card.new == true && !session.revealed { Pinyin.coloured(card.pinyin, onMist: true).font(.title2.italic()) }
                if session.revealed { answer(card, showChinese: false) }
            case .production:
                Text(card.english).font(.title2).multilineTextAlignment(.center).accessibilityIdentifier("card.prompt")
                TextField("Type the Chinese", text: $session.typed)
                    .font(.title)
                    .multilineTextAlignment(.center)
                    .textFieldStyle(.roundedBorder)
                    .focused($typing)
                    .submitLabel(.done)
                    .onSubmit { session.revealed = true }
                    .disabled(session.revealed)
                if session.revealed {
                    Label(session.typedRight ? "Exactly right" : "Not quite", systemImage: session.typedRight ? "checkmark.circle" : "xmark.circle")
                        .foregroundStyle(session.typedRight ? Theme.deepJade : Theme.deepCinnabar)
                    if !session.typedRight { askClaude }
                    answer(card, showChinese: true)
                }
            case .listening:
                Button { Speaker.chinese(card.chinese) } label: {
                    Label("Play again", systemImage: "speaker.wave.2").font(.title2)
                }
                .onAppear { Speaker.chinese(card.chinese) }
                if session.revealed { answer(card, showChinese: true) }
            case .sentence:
                Text(card.cloze ?? "").font(.title2).multilineTextAlignment(.center)
                Text(card.english).font(.subheadline).foregroundStyle(Theme.soft)
                if session.revealed {
                    Text(card.sentence ?? "").font(.title3)
                    answer(card, showChinese: true)
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: 220, alignment: .top)
        .contentShape(.rect)
        .onTapGesture { if session.mode.asking(card) != .production { session.revealed = true } }
        .id(card.id)
    }

    /// For a typed answer that isn't exact: Claude's view, when signed in.
    @ViewBuilder
    private var askClaude: some View {
        if let grade = session.claudeGrade {
            VStack(spacing: 4) {
                Label(grade.correct ? "Claude: that works" : "Claude: not quite", systemImage: "sparkles")
                    .foregroundStyle(grade.correct ? Theme.deepJade : Theme.deepCinnabar)
                Text(grade.feedback).font(.callout).multilineTextAlignment(.center)
                Text("Claude suggests \(Self.ratings[min(max(grade.rating, 0), 3)]).").font(.caption).foregroundStyle(Theme.soft)
            }
        } else if session.typed.trimmingCharacters(in: .whitespaces).isEmpty {
            EmptyView()
        } else if let claude = account.claude {
            Button {
                Task { await session.askClaude(via: claude) }
            } label: {
                if session.askingClaude { ProgressView() } else { Label("Ask Claude", systemImage: "sparkles") }
            }
            .disabled(session.askingClaude)
        } else {
            Text(ClaudeTrouble.signedOut("Asking Claude about an answer that isn't exact"))
                .font(.caption).foregroundStyle(Theme.soft).multilineTextAlignment(.center)
        }
        if let note = session.claudeNote {
            Text(note).font(.caption).foregroundStyle(Theme.deepCinnabar).multilineTextAlignment(.center)
        }
    }

    /// The Chinese, large; a grammar card's pattern is long and shrinks.
    private func word(_ text: String, size: CGFloat) -> some View {
        Text(text).font(Theme.heading(size)).lineLimit(3).minimumScaleFactor(0.4).multilineTextAlignment(.center)
    }

    static let ratings = ["Again", "Hard", "Good", "Easy"]

    private func answer(_ card: Card, showChinese: Bool) -> some View {
        VStack(spacing: 6) {
            if showChinese { word(card.chinese, size: 56) }
            Pinyin.coloured(card.pinyin, onMist: true).font(.title2.italic())
            Text(card.english).font(.title3).multilineTextAlignment(.center)
            if let ex = card.examples?.first, session.mode.asking(card) != .sentence {
                Text(ex.hasPrefix("- ") ? String(ex.dropFirst(2)) : ex).font(.callout).foregroundStyle(Theme.soft).multilineTextAlignment(.center)
            }
            // Stacked at accessibility sizes, where side by side they break
            // mid-word ("Rea / d / alo / ud").
            let row = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 10))
            row {
                Button { Speaker.chinese(card.sentence ?? card.chinese) } label: {
                    Label("Read aloud", systemImage: "speaker.wave.2")
                }
                Button { shadowing = card } label: { Label("Shadow", systemImage: "mic") }
            }
            .buttonStyle(OutlineButton())
            .padding(.top, 8)
        }
    }

    @ViewBuilder
    private func controls(_ card: Card) -> some View {
        if session.revealed {
            if typeSize.isAccessibilitySize {
                VStack(spacing: 8) { ratings(0...3) }
            } else {
                HStack(spacing: 8) { ratings(0...3) }
            }
        } else if session.mode.asking(card) == .production {
            Button("Check") { session.revealed = true; typing = false }
                .buttonStyle(WideButton())
        } else {
            Button("Show answer") { session.revealed = true }
                .buttonStyle(WideButton())
        }
    }

    /// Four in a row, or one column at accessibility text sizes, where four
    /// in a row read "A…" / "G…" (#893).
    private func ratings(_ values: ClosedRange<Int>) -> some View {
        ForEach(Array(values), id: \.self) { rating(Self.ratings[$0], $0) }
    }

    private func rating(_ title: String, _ value: Int) -> some View {
        Button { Task { await session.rate(value) } } label: {
            Text(title).lineLimit(1).minimumScaleFactor(0.8)
        }
        .buttonStyle(TileButton(usual: value == 2))
        .accessibilityLabel(title)
    }

    private var swipe: SidewaysPan {
        SidewaysPan { dx in
            drag = session.revealed ? CGSize(width: dx, height: 0) : .zero
        } ended: { dx in
            drag = .zero
            guard session.revealed, abs(dx) > 100 else { return }
            Task { await session.rate(dx > 0 ? 2 : 0) }
        }
    }

    private var summary: some View {
        let right = session.answers.filter(\.correct).count
        return VStack(spacing: 14) {
            Text(session.answers.isEmpty ? "Nothing due" : "Session done").font(Theme.heading(34))
            Text(session.answers.isEmpty
                 ? "No cards are due for this mode right now."
                 : "\(right) of \(session.answers.count) remembered. "
                    + (!session.unsaved ? "They're saved, and camp is updated." : "Each answer is saved."))
            if let note = session.saveNote { Text(note).foregroundStyle(Theme.deepCinnabar) }
            if session.saveNote != nil, session.unsaved {
                Button("Try again") { Task { await session.finish() } }
                    .buttonStyle(WideButton())
                    .disabled(session.saving)
                    .accessibilityIdentifier("study.saveAgain")
            }
            if session.mode != .sentence {
                Button("Study 10 more new words") { Task { await session.studyAhead() } }
                    .buttonStyle(OutlineButton())
                    .disabled(session.saving)
                    .accessibilityIdentifier("study.ahead")
            }
        }
        .multilineTextAlignment(.center)
    }
}

/// A sideways pan for the card's swipe. It begins only when a drag is
/// mostly horizontal, so up and down drags still scroll the screen: on
/// iOS 18 a SwiftUI DragGesture inside a ScrollView takes them all (#893).
struct SidewaysPan: UIGestureRecognizerRepresentable {
    var changed: (CGFloat) -> Void
    var ended: (CGFloat) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        let dx = pan.translation(in: pan.view).x
        switch pan.state {
        case .changed: changed(dx)
        case .ended: ended(dx)
        case .cancelled, .failed: changed(0)
        default: break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return true }
            let v = pan.velocity(in: pan.view)
            return abs(v.x) > abs(v.y)
        }
    }
}
