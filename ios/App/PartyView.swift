import SwiftUI

/// Camp's rows to the party's bonds and the character forge.
struct PartyDoors: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            row("师徒情谊 Bonds", "Talk with the disciples, duel in idioms, read the scenes bonds open",
                symbol: "person.3", id: "door.party") { PartyView() }
            row("字炉 Character forge", "Build the characters you're learning from their parts",
                symbol: "flame", id: "door.forge") { ForgeView() }
        }
    }

    private func row(_ title: String, _ subtitle: String, symbol: String, id: String,
                     @ViewBuilder to: @escaping () -> some View) -> some View {
        NavigationLink(destination: to) {
            Label {
                VStack(alignment: .leading) {
                    Text(title).font(.headline)
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: symbol).foregroundStyle(Theme.ochre)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(.background.secondary, in: .rect(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }
}

/// 师徒 The party and its bonds, by the Mac's rules: the four disciples on
/// the road, each with their bond's rank beside them, and for the one
/// chosen what raises the bond, the assist upgraded at 信任, and the scenes
/// each rank opens. Bonds grow by talking in Chinese and by idiom duels,
/// both with Claude through the game's server.
struct PartyView: View {
    @Environment(Engine.self) private var engine
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var party: Party?
    @State private var chosen = "孙悟空"
    @State private var reading: SceneRef?
    @State private var talking = false
    @State private var duelling = false
    @State private var error: String?

    private struct SceneRef: Identifiable { let n: Int; var id: Int { n } }

    var body: some View {
        GeometryReader { geo in
            let painting = PartyPainting(screen: CGSize(width: geo.size.width, height: geo.safeAreaInsets.top + geo.size.height + geo.safeAreaInsets.bottom))
            ZStack {
                backdrop(painting)
                if let party, let member = party.members.first(where: { $0.name == chosen }) {
                    page(party, member, painting: painting, top: geo.safeAreaInsets.top, height: geo.size.height)
                } else if let error {
                    ContentUnavailableView("The party isn't here", systemImage: "person.3", description: Text(error))
                } else {
                    ProgressView()
                }
            }
        }
        .foregroundStyle(Theme.ink)
        .navigationTitle("师徒 Party & Bonds")
        .paintedBar()
        .task { await load() }
        .sheet(item: $reading) { ref in
            NavigationStack { BondSceneView(name: chosen, n: ref.n) }.environment(engine)
        }
        .fullScreenCover(isPresented: $talking, onDismiss: { Task { await load() } }) {
            NavigationStack { BondTalkView(name: chosen) }.environment(engine)
        }
        .fullScreenCover(isPresented: $duelling, onDismiss: { Task { await load() } }) {
            NavigationStack { IdiomDuelView(name: chosen) }.environment(engine)
        }
    }

    private func load() async {
        do { party = try await engine.party() } catch { self.error = error.localizedDescription }
    }

    private func backdrop(_ painting: PartyPainting) -> some View {
        Theme.mist
            .overlay(alignment: .topLeading) {
                Image(PartyPainting.name).resizable()
                    .frame(width: PartyPainting.size.width * painting.scale, height: PartyPainting.size.height * painting.scale)
                    .offset(x: painting.origin.x, y: painting.origin.y)
            }
            .overlay(alignment: .top) {
                LinearGradient(colors: [Theme.mist.opacity(0.7), Theme.mist.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 130)
            }
            .clipped()
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }

    private func page(_ party: Party, _ m: Party.Member, painting: PartyPainting, top: CGFloat, height: CGFloat) -> some View {
        let large = typeSize.isAccessibilitySize
        let gap = large ? height * 0.2 : painting.bottom - top
        return ScrollViewReader { proxy in
            VStack(spacing: 0) {
                ScrollView {
                    ZStack(alignment: .top) {
                        if !large { tags(party, painting: painting, top: top).frame(height: gap) }
                        VStack(alignment: .leading, spacing: 18) {
                            if large { names(party) }
                            bond(m)
                            if large { actions(m, proxy) }
                            scenes(m).id("scenes")
                            Text("Bonds grow by talking in Chinese (up to \(party.talkCap) points a day), by idiom duels, and when a companion's assist helps you win with fresh words.")
                                .font(.footnote).foregroundStyle(Theme.soft)
                        }
                        .onMist(gap: gap)
                    }
                }
                .fadesBelowBar()
                .overlay(alignment: .bottom) {
                    if !large { Theme.fade.frame(height: 28).allowsHitTesting(false).accessibilityHidden(true) }
                }
                if !large {
                    actions(m, proxy)
                        .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
                        .background(Theme.mist)
                }
            }
        }
    }

    /// Each disciple's name and rank beside them in the painting. They stay
    /// with it while the page scrolls up over them.
    private func tags(_ party: Party, painting: PartyPainting, top: CGFloat) -> some View {
        ZStack {
            ForEach(party.members) { m in
                if let place = painting.tag(m.name) {
                    tag(m).position(x: place.x, y: max(place.y - top, 46)) // clear of the bar
                }
            }
        }
        .visualEffect { tags, page in tags.offset(y: max(0, -page.frame(in: .scrollView).minY)) }
    }

    private func tag(_ m: Party.Member) -> some View {
        let on = m.name == chosen
        return Button { choose(m) } label: {
            VStack(spacing: 0) {
                Text(m.name).font(Theme.heading(16))
                Text(m.joined ? m.rank : "第\(m.stage)难").font(.caption).foregroundStyle(on ? .white : Theme.soft)
            }
            .lineLimit(1).fixedSize()
            .padding(.horizontal, 12)
            .frame(minHeight: 46)
            .foregroundStyle(on ? .white : Theme.ink)
            .background(on ? Theme.deepJade : Theme.mist.opacity(0.94), in: .rect(cornerRadius: 14))
            .contentShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.large) // the figures leave no more room; larger text gets a list
        .accessibilityLabel(label(m))
        .accessibilityAddTraits(on ? .isSelected : [])
        .accessibilityIdentifier("party.\(m.name)")
    }

    /// The disciples as a list, for text too large to lie on the painting.
    private func names(_ party: Party) -> some View {
        VStack(spacing: 0) {
            ForEach(party.members) { m in
                Button { choose(m) } label: { MistRow(title: m.name, detail: m.joined ? m.rank : "joins at 第\(m.stage)难", symbol: m.name == chosen ? "checkmark" : "person") }
                    .buttonStyle(.plain)
                    .accessibilityLabel(label(m))
                    .accessibilityAddTraits(m.name == chosen ? .isSelected : [])
                    .accessibilityIdentifier("party.\(m.name)")
            }
        }
    }

    private func label(_ m: Party.Member) -> String {
        "\(m.name) \(m.english), " + (m.joined ? "\(m.rank) \(m.rankEnglish)" : "joins at tribulation \(m.stage)")
    }

    private func choose(_ m: Party.Member) {
        withAnimation(.easeOut(duration: 0.2)) { chosen = m.name }
    }

    /// Who they are, how far the bond has come, and what it brings.
    private func bond(_ m: Party.Member) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 12) { name(m); Spacer(minLength: 8); rank(m) }
                VStack(alignment: .leading, spacing: 6) { name(m); rank(m) }
            }
            (Text(m.ability).font(.callout.weight(.semibold)) + Text(" \(m.abilityDesc)").font(.callout))
            if !m.joined {
                Text("\(m.name) joins the pilgrimage at tribulation \(m.stage).").font(.footnote).foregroundStyle(Theme.deepOchre)
            }
            if let next = m.next, let more = m.toNext {
                ProgressView(value: Double(m.points), total: Double(m.points + more)).tint(Theme.deepJade)
                Text("\(m.rankEnglish), \(m.points) points · \(more) more to \(next)").font(.footnote).foregroundStyle(Theme.soft)
            } else {
                Text("\(m.rankEnglish), \(m.points) points").font(.footnote).foregroundStyle(Theme.soft)
            }
            Text(m.upgraded == true ? "Upgraded assist: \(m.upgrade)" : "At \(m.upgradeAt): \(m.upgrade)")
                .font(.footnote).foregroundStyle(m.upgraded == true ? Theme.deepJade : Theme.soft)
            if m.joined, let why = m.refusal { Text(why).font(.footnote).foregroundStyle(Theme.deepOchre) }
        }
        .fixedSize(horizontal: false, vertical: true) // or its lines are cut short instead of wrapping
    }

    @ViewBuilder private func name(_ m: Party.Member) -> some View {
        Text(m.name).font(Theme.heading(40)).accessibilityAddTraits(.isHeader)
        Text(m.english).font(.callout)
    }

    private func rank(_ m: Party.Member) -> some View {
        Text(m.rank).font(Theme.heading(22)).foregroundStyle(Theme.deepJade).lineLimit(1)
            .accessibilityIdentifier("member.rank")
    }

    /// Talk and duel, and a way down to the scenes.
    private func actions(_ m: Party.Member, _ proxy: ScrollViewProxy) -> some View {
        HStack(spacing: 8) {
            Button { talking = true } label: { MistTile(chinese: "谈心", english: "Talk") }
                .disabled(!m.talks)
                .accessibilityLabel("谈心 Talk with \(m.english)")
                .accessibilityIdentifier("member.talk")
            Button { duelling = true } label: { MistTile(chinese: "接龙", english: "Idiom duel") }
                .disabled(!m.duels)
                .accessibilityLabel("成语接龙 Idiom duel with \(m.english)")
                .accessibilityIdentifier("member.duel")
            if !typeSize.isAccessibilitySize {
                Button { withAnimation { proxy.scrollTo("scenes", anchor: UnitPoint(x: 0.5, y: 0.1)) } } label: { MistTile(chinese: "情节", english: "Scenes") }
                    .accessibilityLabel("情节 Scenes, further down")
                    .accessibilityIdentifier("member.scenes")
            }
        }
        .buttonStyle(.plain)
    }

    private func scenes(_ m: Party.Member) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("情节 Scenes").font(Theme.heading(18)).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(m.scenes.enumerated()), id: \.offset) { i, s in
                    Button { reading = SceneRef(n: i) } label: {
                        MistRow(title: s.open ? s.title ?? "" : "？？？", detail: s.open ? s.english ?? "" : "Opens at \(s.opensAt ?? "a later rank")",
                                symbol: s.open ? "book" : "lock", leads: s.open)
                    }
                    .buttonStyle(RowButton())
                    .disabled(!s.open)
                    .accessibilityIdentifier("member.scene.\(i)")
                }
            }
        }
    }
}

/// Where the party's painting lies on a screen: the pilgrims across its
/// width, their feet a little past halfway down.
struct PartyPainting {
    /// The vista with all four disciples on the road.
    static let name = "vista-xiliang"
    static let size = CGSize(width: 1400, height: 781)
    /// The middle of a tag beside each disciple, on the painting.
    private static let tags = [
        "孙悟空": CGPoint(x: 690, y: 570), "白龙马": CGPoint(x: 760, y: 395),
        "猪八戒": CGPoint(x: 1040, y: 625), "沙悟净": CGPoint(x: 1125, y: 335),
    ]

    let screen: CGSize
    let scale: CGFloat
    let origin: CGPoint

    init(screen: CGSize) {
        self.screen = screen
        // From 孙悟空's staff to 沙悟净's pack is 550 across; smaller on a
        // short screen, but never so small that the painting ends inside it.
        scale = max(min(screen.width / 550, screen.height * 0.0009), screen.width / Self.size.width)
        origin = CGPoint(x: min(0, max(screen.width - Self.size.width * scale, screen.width / 2 - 905 * scale)),
                         y: min(0, screen.height * 0.555 - 755 * scale))
    }

    /// The painting's lower edge, where the mist is whole.
    var bottom: CGFloat { origin.y + Self.size.height * scale }

    /// Where name's tag goes on the screen, kept whole at its sides.
    func tag(_ name: String) -> CGPoint? {
        Self.tags[name].map { CGPoint(x: min(max(origin.x + $0.x * scale, 52), screen.width - 52), y: origin.y + $0.y * scale) }
    }
}

/// A bond scene, read word by word: pinyin over the characters (shown from
/// the start for early learners), a tap glosses a word, and the English.
private struct BondSceneView: View {
    let name: String
    let n: Int
    @Environment(Engine.self) private var engine
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var scene: BondScene?
    @State private var pinyin: Bool?
    @State private var english: Bool?
    @State private var error: String?

    var body: some View {
        GeometryReader { geo in
            ZStack {
                PaintedBackdrop(painting: PartyPainting.name, share: 0.4)
                ScrollView { page.onMist(gap: typeSize.isAccessibilitySize ? 16 : geo.size.height * 0.2) }
                    .fadesBelowBar()
            }
        }
        .foregroundStyle(Theme.ink)
        .navigationTitle(scene?.title ?? "")
        .paintedBar()
        .toolbar {
            // The title is the page's heading; the bar has no room for it.
            ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1).accessibilityHidden(true) }
            ToolbarItem(placement: .topBarLeading) { Button("Close") { dismiss() }.tint(Theme.deepJade) }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Toggle("拼音", isOn: Binding(get: { pinyin ?? engine.early }, set: { pinyin = $0 })).toggleStyle(.button).tint(Theme.deepJade)
                Toggle("English", isOn: Binding(get: { english ?? engine.early }, set: { english = $0 })).toggleStyle(.button).tint(Theme.deepJade)
            }
        }
        .task {
            do { scene = try await engine.bondScene(name, n) } catch { self.error = error.localizedDescription }
        }
    }

    private var page: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let scene {
                VStack(alignment: .leading, spacing: 2) {
                    Text(scene.title).font(Theme.heading(36)).accessibilityAddTraits(.isHeader)
                    Text(scene.englishTitle).font(.subheadline)
                }
                ForEach(Array(scene.lines.enumerated()), id: \.offset) { _, l in
                    BondGlossedLine(tokens: l.tokens, pinyin: pinyin ?? engine.early)
                }
                if english ?? engine.early { Text(scene.english).font(.callout).foregroundStyle(Theme.soft) }
            } else if let error {
                Text(error).foregroundStyle(Theme.deepCinnabar)
            } else {
                ProgressView()
            }
        }
    }
}

/// A line of glossed words, pinyin over each character group; a tap on a
/// word shows its pinyin and English under the line.
struct BondGlossedLine: View {
    let tokens: [Reading.Token]
    var pinyin = true
    var size: CGFloat = 22
    @State private var tapped: Reading.Token?

    var body: some View {
        let pieces = Punctuation.split(tokens)
        VStack(alignment: .leading, spacing: 4) {
            FlowLayout(spacing: 2, lineSpacing: 6) {
                ForEach(Array(pieces.enumerated()), id: \.offset) { n, tok in
                    VStack(spacing: 0) {
                        if pinyin {
                            Group { if let p = tok.pinyin { Pinyin.coloured(p, onMist: true) } else { Text(" ") } }.font(.caption2)
                        }
                        Text(tok.text).font(.system(size: size))
                            .background(tapped == tok ? Theme.ochre.opacity(0.35) : .clear, in: .rect(cornerRadius: 4))
                    }
                    .onTapGesture { if tok.english != nil { tapped = tapped == tok ? nil : tok } }
                    .layoutValue(key: StaysWithPrevious.self, value: n > 0 && Punctuation.joins(pieces[n - 1].text, tok.text))
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(tokens.map(\.text).joined())
            if let t = tapped, let en = t.english {
                (Text(t.text + "  ") + Pinyin.coloured(t.pinyin ?? "", onMist: true) + Text("  " + en)).font(.footnote)
            }
        }
    }
}
