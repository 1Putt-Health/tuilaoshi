import SpriteKit
import SwiftUI

/// The towns on the road west: those the road has reached open, the rest
/// wait for their tribulation.
struct TownListView: View {
    @Environment(Engine.self) private var engine
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var towns: [TownEntry] = []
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
            if let error { ContentUnavailableView("No towns", systemImage: "building.columns", description: Text(error)) }
        }
        .navigationTitle("城镇 Towns")
        .paintedBar()
        .task {
            do { towns = try await engine.towns() } catch { self.error = error.localizedDescription }
        }
    }

    private var list: some View {
        List {
            Section {
                ForEach(towns) { t in
                    if t.reached {
                        NavigationLink { TownView(id: t.id, title: "\(t.name) \(t.english)") } label: { row(t) }
                            .accessibilityIdentifier("town.\(t.id)")
                    } else {
                        row(t).foregroundStyle(Theme.soft)
                    }
                }
            } footer: {
                Text("A town opens once the road reaches it: its tribulation is the one you are on, or behind you.")
                    .foregroundStyle(Theme.soft)
            }
        }
    }

    private func row(_ t: TownEntry) -> some View {
        HStack(spacing: 14) {
            if t.reached, !typeSize.isAccessibilitySize { TownThumbnail(id: t.id) } // the largest names need the room
            VStack(alignment: .leading, spacing: 2) {
                Text(t.name).font(Theme.heading(20))
                Text(t.english).font(.subheadline).foregroundStyle(Theme.soft)
                if typeSize.isAccessibilitySize, !t.reached { lock(t) } // no room beside the name
            }
            Spacer()
            if !typeSize.isAccessibilitySize, !t.reached { lock(t) }
        }
    }

    private func lock(_ t: TownEntry) -> some View {
        Label("第\(t.stage)难", systemImage: "lock").font(.caption).labelStyle(.titleAndIcon)
    }
}

/// A town's painting, small, on its row; shrunk off the main thread, as
/// the paintings are as big as the screen.
private struct TownThumbnail: View {
    let id: String
    @State private var image: UIImage?

    var body: some View {
        Theme.tile
            .overlay { if let image { Image(uiImage: image).resizable().scaledToFill() } }
            .frame(width: 56, height: 56)
            .clipShape(.rect(cornerRadius: 12))
            .accessibilityHidden(true)
            .task {
                guard let full = UIImage(named: "town-\(id)"), full.size.width > 0 else { return }
                let width: CGFloat = 168
                image = await full.byPreparingThumbnail(ofSize: CGSize(width: width, height: width * full.size.height / full.size.width))
            }
    }
}

/// A town: under its painting its name and board, and further down its
/// pastimes and papers, each a tap away, as the Mac's town screen has them
/// a key away. The inn and the store stay at hand below.
struct TownView: View {
    let id: String
    let title: String
    @Environment(Engine.self) private var engine
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage(PinyinSetting.key) private var showPinyin = true
    @State private var town: TownState?
    @State private var note: String?
    @State private var action = TownAction()
    @State private var error: String?
    @State private var scene: TownScene?
    @State private var inSight = true // the painting rests under the town's own screens

    var body: some View {
        GeometryReader { geo in
            ZStack {
                backdrop
                if let town {
                    page(town, height: geo.size.height)
                } else if let error {
                    ContentUnavailableView("The town didn't open", systemImage: "building.columns", description: Text(error))
                } else {
                    ProgressView()
                }
            }
        }
        .foregroundStyle(Theme.ink)
        .navigationTitle(title)
        .paintedBar()
        .toolbar {
            // The town's name stands large on the page.
            ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1).accessibilityHidden(true) }
            ToolbarItem(placement: .topBarTrailing) {
                Toggle("Pinyin", isOn: $showPinyin).toggleStyle(.button).tint(Theme.deepJade)
            }
        }
        .onDisappear { inSight = false }
        .onAppear {
            inSight = true
            if scene == nil { scene = TownScene(town: id, size: CGSize(width: 390, height: 760)) }
            Task { await load() }
        }
    }

    /// The town's painting (scripts/ios-art.sh), alive in a TownScene, down
    /// to where the page always covers it; mist where there is none.
    private var backdrop: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                Theme.mist
                if let scene {
                    SpriteView(scene: scene, isPaused: !inSight, options: [.allowsTransparency])
                        .frame(height: geo.size.height * 0.88)
                        .overlay(alignment: .top) {
                            LinearGradient(colors: [Theme.mist.opacity(0.7), Theme.mist.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 130)
                        }
                        .overlay(alignment: .bottom) { Theme.fade.frame(height: 110) }
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .accessibilityIdentifier("town.painting")
    }

    private func page(_ t: TownState, height: CGFloat) -> some View {
        let large = typeSize.isAccessibilitySize
        let gap = scene == nil ? 16 : height * (large ? 0.2 : 0.46)
        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header(t)
                    if large { services(t); outcome }
                    board(t)
                    pastimes(t)
                    papers(t)
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
                .frame(maxWidth: .infinity, minHeight: max(0, height - gap), alignment: .topLeading)
                .background {
                    VStack(spacing: 0) {
                        Theme.fade.frame(height: 72)
                        Theme.mist
                    }
                    .padding(.top, -72)
                }
                .padding(.top, gap)
            }
            .fadesBelowBar()
            .overlay(alignment: .bottom) {
                // Rows melt away above the tiles instead of being cut.
                if !large { Theme.fade.frame(height: 28).allowsHitTesting(false).accessibilityHidden(true) }
            }
            if !large {
                VStack(alignment: .leading, spacing: 8) {
                    outcome
                    services(t)
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
                .background(Theme.mist)
            }
        }
    }

    /// What came of the last thing done.
    @ViewBuilder private var outcome: some View {
        if let note {
            Text(note).font(.callout).foregroundStyle(Theme.deepOchre)
                .accessibilityIdentifier("town.note")
        }
        TownTrouble(action: action)
    }

    private func load() async {
        do { town = try await engine.town(id) } catch { self.error = error.localizedDescription }
    }

    /// Does a plain service and shows what came of it.
    private func perform(_ what: String) {
        Task {
            await action.run {
                note = nil
                note = try await engine.townDo(id, what)
                town = try await engine.town(id)
            }
        }
    }

    private func header(_ t: TownState) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 12) { name(t); Spacer(minLength: 8); purse(t) }
                VStack(alignment: .leading, spacing: 6) { name(t); purse(t) }
            }
            HStack(alignment: .top) {
                ChineseText(text: t.desc)
                Spacer(minLength: 8)
                Button { Speaker.chinese(t.desc) } label: {
                    Image(systemName: "speaker.wave.2").foregroundStyle(Theme.deepJade).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Read the town aloud")
            }
            Text(t.descEnglish).font(.callout).foregroundStyle(Theme.soft)
        }
    }

    @ViewBuilder private func name(_ t: TownState) -> some View {
        Text(t.name).font(Theme.heading(40)).accessibilityAddTraits(.isHeader)
        Text(t.english).font(.callout)
    }

    private func purse(_ t: TownState) -> some View {
        HStack(spacing: 12) {
            Text("\(t.tongqian) 铜钱").accessibilityIdentifier("town.purse")
            Text("\(t.food) 斋饭")
        }
        .font(.subheadline.weight(.semibold).monospacedDigit()).lineLimit(1)
    }

    /// Rows under a heading, with hairlines between them.
    private func section<Rows: View>(_ title: String, @ViewBuilder _ rows: () -> Rows) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(Theme.heading(18)).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) { rows() }
        }
    }

    private func link<Screen: View>(_ title: String, _ detail: String, _ symbol: String, id: String, @ViewBuilder _ screen: @escaping () -> Screen) -> some View {
        NavigationLink(destination: screen) { TownRow(title: title, detail: detail, symbol: symbol, leads: true) }
            .buttonStyle(.plain)
            .accessibilityIdentifier(id)
    }

    private func board(_ t: TownState) -> some View {
        section("告示栏 Notice board") {
            ForEach(t.quests) { q in
                NavigationLink { QuestScreen(town: id, quest: q.id) } label: {
                    TownRow(title: q.title, detail: "\(q.giver) · \(q.giverEnglish)", status: status(q), done: q.status == "done", leads: true)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("quest.\(q.id)")
            }
        }
    }

    private func status(_ q: TownState.Quest) -> String {
        switch q.status {
        case "done": "✓ done"
        case "tomorrow": "tomorrow"
        case "collect": "★ collect"
        case "hunting": "hunting \(q.beaten ?? 0)/\(q.count ?? 0)"
        default:
            switch q.kind {
            case "write": "write · up to +\(q.pay) 铜钱"
            case "hunt": "hunt · +\(q.pay) 铜钱"
            default: "read · +\(q.pay) 铜钱"
            }
        }
    }

    /// The inn and the store: four tiles in a row, or two at large text.
    private func services(_ t: TownState) -> some View {
        Group {
            if typeSize >= .xxLarge {
                VStack(spacing: 8) {
                    HStack(spacing: 8) { rest(t); food(t) }
                    HStack(spacing: 8) { sandals(t); trade(t) }
                }
            } else {
                HStack(spacing: 8) { rest(t); food(t); sandals(t); trade(t) }
            }
        }
        .buttonStyle(.plain)
        .disabled(action.busy)
    }

    private func rest(_ t: TownState) -> some View {
        Button { perform("rest") } label: { TownTile(chinese: "客栈", english: "Rest", price: "\(t.prices.inn) 铜钱") }
            .accessibilityLabel("客栈 Rest at the inn. Heals you and the party, \(t.prices.inn) 铜钱")
            .accessibilityIdentifier("town.rest")
    }

    private func food(_ t: TownState) -> some View {
        NavigationLink { BuyScreen(town: id, sandals: false) } label: { TownTile(chinese: "斋饭", english: "Food", price: "\(t.prices.food) 铜钱") }
            .accessibilityLabel("买斋饭 Buy food. \(t.prices.foodBundle) 斋饭 for \(t.prices.food) 铜钱, said with the right measure word")
            .accessibilityIdentifier("town.buy")
    }

    private func sandals(_ t: TownState) -> some View {
        NavigationLink { BuyScreen(town: id, sandals: true) } label: { TownTile(chinese: "草鞋", english: "Sandals", price: "\(t.prices.sandals) 铜钱") }
            .accessibilityLabel("买草鞋 Straw sandals. \(t.prices.sandals) 铜钱 a pair, for the whole party")
            .accessibilityIdentifier("town.sandals")
    }

    private func trade(_ t: TownState) -> some View {
        Button { perform("trade") } label: { TownTile(chinese: "换", english: "Trade", price: "+\(t.prices.barter) 斋饭") }
            .accessibilityLabel("换 Trade a material. \(t.prices.barter) 斋饭 for one material from the pack")
            .accessibilityIdentifier("town.trade")
    }

    private func pastimes(_ t: TownState) -> some View {
        section("城里 About town") {
            link("讨价还价 Haggle", "Bargain in Chinese for a sack of \(t.prices.haggle) 斋饭", "bubble.left.and.bubble.right", id: "town.haggle") { HaggleScreen(town: id) }
            Button { perform("offer") } label: {
                TownRow(title: "寺庙 An offering", detail: "Lifts the party's spirits, once a day · \(t.prices.offering) 铜钱", symbol: "flame")
            }
            .buttonStyle(.plain)
            .disabled(action.busy)
            .accessibilityIdentifier("town.offer")
            link("化缘 Ask for alms", "Once a day: +\(t.prices.alms) 斋饭 if asked well", "hands.and.sparkles", id: "town.alms") { AlmsScreen(town: id) }
            link(t.feast ? "元宵灯会 The Lantern Festival" : "灯谜 A lantern riddle",
                 t.feast ? "Three riddles today, at \(t.prices.riddle) 铜钱 each" : "Guess the character for \(t.prices.riddle) 铜钱",
                 "lightbulb", id: "town.riddle") { RiddleScreen(town: id) }
            link("任务 An errand", "Someone needs help, once a day: get it across in Chinese", "figure.walk", id: "town.errand") { ErrandScreen(town: id) }
            link("火眼金睛 Fiery Eyes", "One of three villagers is a demon: question them and unmask it for \(t.prices.bounty) 铜钱", "eye", id: "town.eyes") { RumourScreen(town: id) }
        }
    }

    private func papers(_ t: TownState) -> some View {
        section("通关文牒 · 石碑 Papers and the stone") {
            if t.gate {
                link("通关文牒 The gate", "The officer asks to see your travel papers", "seal", id: "town.gate") { GateScreen(town: id) }
            }
            link("通关文牒 Your travel rescript", "\(t.seals) of \(t.allSeals) seals", "book.closed", id: "town.passport") { PassportScreen() }
            switch t.stone {
            case "open":
                TownRow(title: "石碑 The roadside stone stands open", detail: t.idiom ?? "", symbol: "square.stack.3d.up")
            case "closed":
                link("石碑 An old stone by the road", "Half covered in moss", "square.stack.3d.up", id: "town.stone") { StoneScreen(town: id) }
            default:
                EmptyView()
            }
        }
    }
}
